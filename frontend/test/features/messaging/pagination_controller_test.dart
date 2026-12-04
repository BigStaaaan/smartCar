import 'package:flutter_test/flutter_test.dart';
import 'package:smartcar/features/messaging/domain/entities/conversation.dart';
import 'package:smartcar/features/messaging/domain/entities/message.dart';
import 'package:smartcar/features/messaging/domain/entities/message_page.dart';
import 'package:smartcar/features/messaging/domain/repositories/messaging_repository.dart';
import 'package:smartcar/features/messaging/domain/usecases/get_messages.dart';
import 'package:smartcar/features/messaging/presentation/providers/messaging_provider.dart';

class _Repository implements MessagingRepository {
  int olderCalls = 0;
  @override
  Future<MessagePage> getMessages(String id,
      {required String otherParticipantId,
      String? cursor,
      int limit = 30}) async {
    if (cursor == null)
      return MessagePage(
          messages: [_message('m2', 2), _message('m3', 3)],
          hasMore: true,
          nextCursor: 'older');
    olderCalls++;
    if (olderCalls == 1) throw Exception('temporary');
    return MessagePage(
        messages: [_message('m1', 1), _message('m2', 2)], hasMore: false);
  }

  @override
  Future<List<Conversation>> getConversations() async => [];
  @override
  Future<Message> sendMessage(String id, String text,
          {required String otherParticipantId}) async =>
      _message('m4', 4);
}

Message _message(String id, int second) => Message(
    id: id,
    conversationId: 'c1',
    sender: MessageSender.driver,
    text: id,
    sentAt: DateTime.utc(2026, 1, 1, 0, 0, second));

void main() {
  test('retries older-page failures and deduplicates page and socket messages',
      () async {
    final repo = _Repository();
    final conversation = Conversation(
        id: 'c1',
        otherParticipantId: 'u2',
        reservationId: 'b1',
        tripTitle: 'Trip',
        otherParticipantName: 'Sam',
        otherParticipantRole: 'Driver',
        lastMessage: null,
        updatedAt: DateTime.utc(2026),
        isReservationAccepted: true);
    final controller =
        ConversationMessagesController(GetMessages(repo), conversation);
    await Future<void>.delayed(Duration.zero);
    controller.upsert(_message('m3', 3));
    await controller.loadOlder();
    expect(controller.olderError, isNotNull);
    await controller.loadOlder();
    controller.upsert(_message('m3', 3));
    controller.upsert(_message('m4', 4));
    expect(controller.state.value!.map((m) => m.id), ['m1', 'm2', 'm3', 'm4']);
    expect(controller.hasMore, isFalse);
    controller.dispose();
  });
}
