import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/messaging_remote_datasource.dart';
import '../../data/datasources/messaging_socket_data_source.dart';
import '../../data/repositories/messaging_repository_impl.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/entities/message_page.dart';
import '../../domain/usecases/get_conversations.dart';
import '../../domain/usecases/get_messages.dart';
import '../../domain/usecases/send_message.dart';

final messagingDataSourceProvider = Provider<MessagingRemoteDataSource>(
  (ref) => MessagingRemoteDataSource(
    ref.watch(driverApiDioProvider),
    () async => FirebaseAuth.instance.currentUser?.getIdToken(),
  ),
);

final messagingRepositoryProvider = Provider<MessagingRepositoryImpl>(
  (ref) => MessagingRepositoryImpl(ref.watch(messagingDataSourceProvider)),
);

final getConversationsProvider = Provider<GetConversations>(
  (ref) => GetConversations(ref.watch(messagingRepositoryProvider)),
);

final getMessagesProvider = Provider<GetMessages>(
  (ref) => GetMessages(ref.watch(messagingRepositoryProvider)),
);

final sendMessageProvider = Provider<SendMessage>(
  (ref) => SendMessage(ref.watch(messagingRepositoryProvider)),
);

final conversationsProvider = FutureProvider<List<Conversation>>(
  (ref) => ref.watch(getConversationsProvider).call(),
);

final messagesProvider = StateNotifierProvider.autoDispose.family<
    ConversationMessagesController, AsyncValue<List<Message>>, Conversation>(
  (ref, conversation) => ConversationMessagesController(
      ref.watch(getMessagesProvider), conversation),
);

final messagingSocketDataSourceProvider = Provider.autoDispose
    .family<MessagingSocketDataSource, Conversation>((ref, conversation) {
  final source = MessagingSocketDataSource(
    dio: ref.watch(driverApiDioProvider),
    getIdToken: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
    conversation: conversation,
  );
  ref.onDispose(source.dispose);
  return source;
});

final messageEventsProvider = StreamProvider.autoDispose
    .family<Message, Conversation>((ref, conversation) {
  final source = ref.watch(messagingSocketDataSourceProvider(conversation));
  source.connect();
  return source.messages;
});

final messageActionsProvider = Provider<MessageActions>(
  (ref) => MessageActions(ref),
);

class MessageActions {
  const MessageActions(this._ref);

  final Ref _ref;

  Future<void> send(Conversation conversation, String text) async {
    final message = await _ref.read(sendMessageProvider).call(
          conversation.id,
          text,
          otherParticipantId: conversation.otherParticipantId,
        );
    _ref.read(messagesProvider(conversation).notifier).upsert(message);
    _ref.invalidate(conversationsProvider);
  }
}

class ConversationMessagesController
    extends StateNotifier<AsyncValue<List<Message>>> {
  ConversationMessagesController(this._getMessages, this._conversation)
      : super(const AsyncLoading()) {
    loadInitial();
  }
  final GetMessages _getMessages;
  final Conversation _conversation;
  String? _cursor;
  bool hasMore = true;
  bool loadingOlder = false;
  Object? olderError;
  final Map<String, Message> _pendingEvents = {};

  Future<void> loadInitial() async {
    state = const AsyncLoading();
    try {
      final page = await _fetch();
      _cursor = page.nextCursor;
      hasMore = page.hasMore;
      state = AsyncData(_unique([...page.messages, ..._pendingEvents.values]));
      _pendingEvents.clear();
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }

  Future<void> loadOlder() async {
    if (loadingOlder || !hasMore || _cursor == null || !state.hasValue) return;
    loadingOlder = true;
    olderError = null;
    try {
      final page = await _fetch(cursor: _cursor);
      _cursor = page.nextCursor;
      hasMore = page.hasMore;
      state = AsyncData(_unique([...page.messages, ...state.value!]));
    } catch (error) {
      olderError = error;
    } finally {
      loadingOlder = false;
    }
  }

  void upsert(Message message) {
    if (!state.hasValue) {
      _pendingEvents[message.id] = message;
      return;
    }
    state = AsyncData(_unique([...state.value!, message]));
  }

  Future<MessagePage> _fetch({String? cursor}) => _getMessages(_conversation.id,
      otherParticipantId: _conversation.otherParticipantId, cursor: cursor);
  List<Message> _unique(List<Message> source) {
    final values = <String, Message>{
      for (final message in source) message.id: message
    }.values.toList()
      ..sort((a, b) {
        final byTime = a.sentAt.compareTo(b.sentAt);
        return byTime == 0 ? a.id.compareTo(b.id) : byTime;
      });
    return values;
  }
}
