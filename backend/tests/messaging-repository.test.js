jest.mock('../src/models/conversation', () => ({ findByPk: jest.fn() }));
jest.mock('../src/models/message', () => ({ findAll: jest.fn(), create: jest.fn() }));
jest.mock('../src/models/booking', () => ({}));
jest.mock('../src/models/trip', () => ({}));
jest.mock('../src/services/authentication/authentication.service', () => ({ User: {} }));
jest.mock('../src/repositories/driver-owner', () => ({
  findOwnerId: jest.fn(async (uid) => ({ passenger: 'p1', driver: 'd1', outsider: 'x1' }[uid] || null)),
}));

const Conversation = require('../src/models/conversation');
const Message = require('../src/models/message');
const repository = require('../src/repositories/messaging/messaging.repository');
const booking = { status: 'CONFIRMED', passengerId: 'p1', trip: { driverId: 'd1' } };
const row = { id: 'c1', booking };
const messageIds = ['00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003'];

beforeEach(() => {
  jest.clearAllMocks();
  Conversation.findByPk.mockImplementation(async (_id, options) => {
    const status = options.include[0].where.status;
    return booking.status === status ? row : null;
  });
});

test.each([['passenger', 'p1'], ['driver', 'd1']])('persists messages as the authorized participant for %s', async (uid, userId) => {
  Message.create.mockResolvedValue({ id: 'm1', conversationId: 'c1', senderId: userId, text: 'Hi', createdAt: new Date(0) });
  const result = await repository.sendMessage(uid, 'c1', ' Hi ');
  expect(result).toMatchObject({ senderId: userId, text: 'Hi' });
  expect(result.recipientUserId).toBeUndefined();
  expect(Message.create).toHaveBeenCalledWith({ conversationId: 'c1', senderId: userId, text: 'Hi' });
});

test('paginates in stable chronological order across equal timestamps and returns a cursor only when more rows exist', async () => {
  const timestamp = new Date('2026-01-01T00:00:00.000Z');
  Message.findAll.mockResolvedValue([
    { id: messageIds[2], createdAt: timestamp, conversationId: 'c1', senderId: 'p1', text: '3' },
    { id: messageIds[1], createdAt: timestamp, conversationId: 'c1', senderId: 'p1', text: '2' },
    { id: messageIds[0], createdAt: timestamp, conversationId: 'c1', senderId: 'p1', text: '1' },
  ]);
  const page = await repository.getMessages('passenger', 'c1', { limit: 2 });
  expect(page.messages.map((message) => message.id)).toEqual(messageIds.slice(1, 3));
  expect(page.hasMore).toBe(true);
  expect(repository.decodeCursor(page.nextCursor)).toEqual({ sentAt: timestamp, id: messageIds[1] });
  const options = Message.findAll.mock.calls[0][0];
  expect(options.order).toEqual([['createdAt', 'DESC'], ['id', 'DESC']]);
  expect(options.limit).toBe(3);
  expect(options.where.conversationId).toBe('c1');
  Message.findAll.mockResolvedValue([{ id: messageIds[0], createdAt: timestamp, conversationId: 'c1', senderId: 'p1', text: '1' }]);
  const older = await repository.getMessages('passenger', 'c1', { limit: 2, cursor: page.nextCursor });
  expect(older.messages.map((message) => message.id)).toEqual([messageIds[0]]);
  expect(older.hasMore).toBe(false);
  expect(older.nextCursor).toBeNull();
});

test('rejects invalid cursors and page sizes and does not read for unauthorized users', async () => {
  await expect(repository.getMessages('passenger', 'c1', { cursor: 'broken' })).rejects.toMatchObject({ statusCode: 400 });
  await expect(repository.getMessages('passenger', 'c1', { limit: 101 })).rejects.toMatchObject({ statusCode: 400 });
  await expect(repository.getMessages('outsider', 'c1', { cursor: 'broken' })).resolves.toBeNull();
  expect(Message.findAll).not.toHaveBeenCalled();
});

test.each([['outsider', 'c1'], ['passenger', 'missing']])('denies nonparticipant or unknown conversation', async (uid, id) => {
  if (id === 'missing') Conversation.findByPk.mockResolvedValue(null);
  expect(await repository.getMessages(uid, id)).toBeNull();
  expect(await repository.sendMessage(uid, id, 'Hi')).toBeNull();
  expect(Message.create).not.toHaveBeenCalled();
});

test('denies a conversation if its booking is no longer confirmed', async () => {
  booking.status = 'CANCELLED';
  expect(await repository.getMessages('passenger', 'c1')).toBeNull();
  expect(await repository.sendMessage('driver', 'c1', 'Hi')).toBeNull();
  expect(Message.create).not.toHaveBeenCalled();
  booking.status = 'CONFIRMED';
});

test.each(['', '  ', 'x'.repeat(5001)])('rejects invalid message text (%s)', async (text) => {
  await expect(repository.sendMessage('passenger', 'c1', text)).rejects.toMatchObject({ statusCode: 400 });
  expect(Conversation.findByPk).not.toHaveBeenCalled();
});
