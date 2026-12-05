import 'dart:async';

import 'package:dio/dio.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../models/message_model.dart';

class MessagingSocketDataSource {
  MessagingSocketDataSource({
    required Dio dio,
    required Future<String?> Function() getIdToken,
    required Conversation conversation,
    MessagingSocketConnection Function(Uri serverUri, String token)?
        socketFactory,
  })  : _dio = dio,
        _getIdToken = getIdToken,
        _conversation = conversation,
        _socketFactory = socketFactory ?? _createSocket;

  final Dio _dio;
  final Future<String?> Function() _getIdToken;
  final Conversation _conversation;
  final MessagingSocketConnection Function(Uri, String) _socketFactory;
  final _messages = StreamController<Message>.broadcast();
  final _receipts = StreamController<Map<String, dynamic>>.broadcast();
  MessagingSocketConnection? _socket;

  Stream<Message> get messages => _messages.stream;
  Stream<Map<String, dynamic>> get receipts => _receipts.stream;

  Future<void> connect() async {
    if (_socket != null) return;
    final token = await _getIdToken();
    if (token == null || token.isEmpty) {
      _messages.addError(
          StateError('Reconnectez-vous pour accéder à vos messages.'));
      return;
    }

    final serverUri = Uri.parse(_dio.options.baseUrl).replace(path: '');
    final socket = _socketFactory(serverUri, token);
    _socket = socket;
    socket.onConnect(() {
      socket.join(_conversation.id, (response) {
        if (response is Map && response['ok'] != true) {
          _messages.addError(StateError(
            response['error']?.toString() ?? 'Conversation access denied',
          ));
        }
      });
    });
    socket.onMessage((payload) {
      if (payload is! Map) return;
      try {
        final message = MessageModel.fromJson(
          Map<String, dynamic>.from(payload),
          otherParticipantId: _conversation.otherParticipantId,
        );
        if (!_messages.isClosed) _messages.add(message);
      } catch (error, stackTrace) {
        if (!_messages.isClosed) _messages.addError(error, stackTrace);
      }
    });
    socket.onRead((payload) {
      if (payload is Map && !_receipts.isClosed) {
        _receipts.add(Map<String, dynamic>.from(payload));
      }
    });
    socket.onConnectError((error) {
      if (!_messages.isClosed) {
        _messages.addError(StateError('Messaging connection failed: $error'));
      }
    });
    socket.connect();
  }

  Future<void> dispose() async {
    final socket = _socket;
    if (socket != null) {
      socket.leave(_conversation.id);
      socket.dispose();
      _socket = null;
    }
    await _messages.close();
    await _receipts.close();
  }

  static MessagingSocketConnection _createSocket(Uri serverUri, String token) {
    final socket = io.io(
      serverUri.toString(),
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setAuth({'token': token})
          .build(),
    );
    return _IoMessagingSocketConnection(socket);
  }
}

abstract interface class MessagingSocketConnection {
  void onConnect(void Function() callback);
  void onMessage(void Function(Object? payload) callback);
  void onConnectError(void Function(Object? error) callback);
  void onRead(void Function(Object? payload) callback);
  void connect();
  void join(String conversationId, void Function(Object? response) acknowledge);
  void leave(String conversationId);
  void dispose();
}

class _IoMessagingSocketConnection implements MessagingSocketConnection {
  _IoMessagingSocketConnection(this._socket);
  final io.Socket _socket;

  @override
  void onConnect(void Function() callback) =>
      _socket.onConnect((_) => callback());

  @override
  void onMessage(void Function(Object? payload) callback) =>
      _socket.on('message:new', callback);

  @override
  void onConnectError(void Function(Object? error) callback) =>
      _socket.onConnectError(callback);

  @override
  void onRead(void Function(Object? payload) callback) =>
      _socket.on('message:read', callback);

  @override
  void connect() => _socket.connect();

  @override
  void join(
      String conversationId, void Function(Object? response) acknowledge) {
    _socket.emitWithAck(
      'conversation:join',
      {'conversationId': conversationId},
      ack: acknowledge,
    );
  }

  @override
  void leave(String conversationId) =>
      _socket.emit('conversation:leave', {'conversationId': conversationId});

  @override
  void dispose() {
    _socket.disconnect();
    _socket.dispose();
  }
}