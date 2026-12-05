const mockIo = {
  use: jest.fn(),
  on: jest.fn(),
  to: jest.fn(),
};
jest.mock('socket.io', () => ({
  Server: jest.fn(() => mockIo),
}));
jest.mock('../src/config/firebase', () => ({
  auth: () => ({
    verifyIdToken: jest.fn(async (token) => {
      if (token === 'valid-token') return { uid: 'firebase-passenger' };
      throw new Error('invalid token');
    }),
  }),
}));
jest.mock('../src/repositories/messaging/messaging.repository', () => ({
  canAccessConversation: jest.fn(async (uid, id) =>
    uid === 'firebase-passenger' && id === 'confirmed-conversation'),
  sendMessage: jest.fn(async () => ({
    id: 'message-1',
    conversationId: 'confirmed-conversation',
    senderId: 'passenger-id',
    text: 'Persisted',
  })),
  markConversationRead: jest.fn(async () => ({
    conversationId: 'confirmed-conversation',
    readerId: 'passenger-id',
    messageIds: ['message-0'],
    count: 1,
    readAt: '2026-12-03T10:05:00.000Z',
  })),
}));

const { attachMessagingSocket, emitNewMessage, emitReadReceipt, conversationRoom } =
  require('../src/modules/messaging/messaging.socket');
const repository = require('../src/repositories/messaging/messaging.repository');
const messagingController = require('../src/modules/messaging/messaging.controller');

beforeEach(() => {
  jest.clearAllMocks();
});

test('requires a valid Firebase token and stores its uid on the socket', async () => {
  attachMessagingSocket({});
  const middleware = mockIo.use.mock.calls[0][0];
  const socket = { handshake: { auth: { token: 'valid-token' } }, data: {} };
  const next = jest.fn();
  await middleware(socket, next);
  expect(next).toHaveBeenCalledWith();
  expect(socket.data.firebaseUid).toBe('firebase-passenger');

  await middleware({ handshake: { auth: {} }, data: {} }, next);
  expect(next).toHaveBeenLastCalledWith(expect.any(Error));
  await middleware({ handshake: { auth: { token: 'invalid' } }, data: {} }, next);
  expect(next).toHaveBeenLastCalledWith(expect.any(Error));
});

test('joins only conversations authorized by confirmed-booking access checks', async () => {
  attachMessagingSocket({});
  const connection = mockIo.on.mock.calls.find(([event]) => event === 'connection')[1];
  const handlers = {};
  const socket = {
    data: { firebaseUid: 'firebase-passenger' },
    on: (event, handler) => { handlers[event] = handler; },
    join: jest.fn(),
    leave: jest.fn(),
  };
  connection(socket);

  const allowedAck = jest.fn();
  await handlers['conversation:join']({ conversationId: 'confirmed-conversation' }, allowedAck);
  expect(repository.canAccessConversation).toHaveBeenCalledWith(
    'firebase-passenger',
    'confirmed-conversation',
  );
  expect(socket.join).toHaveBeenCalledWith(conversationRoom('confirmed-conversation'));
  expect(allowedAck).toHaveBeenCalledWith({ ok: true });

  const deniedAck = jest.fn();
  await handlers['conversation:join']({ conversationId: 'someone-elses-chat' }, deniedAck);
  expect(socket.join).toHaveBeenCalledTimes(1);
  expect(deniedAck).toHaveBeenCalledWith({ ok: false, error: 'Conversation not found' });

  const malformedAck = jest.fn();
  await handlers['conversation:join']({}, malformedAck);
  expect(malformedAck).toHaveBeenCalledWith({ ok: false, error: 'conversationId is required' });
});

test('leaves rooms and emits persisted messages only to their conversation room', async () => {
  attachMessagingSocket({});
  const connection = mockIo.on.mock.calls.find(([event]) => event === 'connection')[1];
  const handlers = {};
  const socket = {
    data: { firebaseUid: 'firebase-passenger' },
    on: (event, handler) => { handlers[event] = handler; },
    leave: jest.fn(),
  };
  connection(socket);
  handlers['conversation:leave']({ conversationId: 'confirmed-conversation' });
  expect(socket.leave).toHaveBeenCalledWith(conversationRoom('confirmed-conversation'));

  const emit = jest.fn();
  mockIo.to.mockReturnValue({ emit });
  const message = { id: 'm1', conversationId: 'confirmed-conversation', text: 'Hi' };
  emitNewMessage(mockIo, message);
  expect(mockIo.to).toHaveBeenCalledWith(conversationRoom(message.conversationId));
  expect(emit).toHaveBeenCalledWith('message:new', message);
});

test('REST send emits only after repository persistence succeeds', async () => {
  attachMessagingSocket({});
  const emit = jest.fn();
  mockIo.to.mockReturnValue({ emit });
  messagingController.setMessagingIo(mockIo);
  const req = {
    user: { uid: 'firebase-passenger' },
    params: { id: 'confirmed-conversation' },
    body: { text: 'Persisted' },
  };
  const res = { status: jest.fn().mockReturnThis(), json: jest.fn() };

  await messagingController.send(req, res);
  expect(repository.sendMessage).toHaveBeenCalledWith(
    'firebase-passenger',
    'confirmed-conversation',
    'Persisted',
  );
  expect(emit).toHaveBeenCalledWith('message:new', expect.objectContaining({
    conversationId: 'confirmed-conversation',
  }));
  expect(res.status).toHaveBeenCalledWith(201);

  repository.sendMessage.mockResolvedValueOnce(null);
  emit.mockClear();
  await messagingController.send(req, res);
  expect(emit).not.toHaveBeenCalled();
});

test('REST markRead emits message:read only after persistence updates messages', async () => {
  const emit = jest.fn();
  mockIo.to.mockReturnValue({ emit });
  messagingController.setMessagingIo(mockIo);

  const req = { user: { uid: 'firebase-passenger' }, params: { id: 'confirmed-conversation' } };
  const res = { status: jest.fn().mockReturnThis(), json: jest.fn() };

  await messagingController.markRead(req, res);
  expect(repository.markConversationRead).toHaveBeenCalledWith('firebase-passenger', 'confirmed-conversation');
  expect(mockIo.to).toHaveBeenCalledWith(conversationRoom('confirmed-conversation'));
  expect(emit).toHaveBeenCalledWith('message:read', expect.objectContaining({
    conversationId: 'confirmed-conversation',
    messageIds: ['message-0'],
    count: 1,
  }));
  expect(res.json).toHaveBeenCalledWith(expect.objectContaining({ count: 1 }));

  emit.mockClear();
  repository.markConversationRead.mockResolvedValueOnce({
    conversationId: 'confirmed-conversation',
    readerId: 'passenger-id',
    messageIds: [],
    count: 0,
    readAt: null,
  });
  await messagingController.markRead(req, res);
  expect(emit).not.toHaveBeenCalled();

  repository.markConversationRead.mockResolvedValueOnce(null);
  await messagingController.markRead(req, res);
  expect(res.status).toHaveBeenCalledWith(404);
  expect(emit).not.toHaveBeenCalled();

  emitReadReceipt(mockIo, { conversationId: 'c2', messageIds: ['m2'], count: 1, readAt: '2026-12-03T10:06:00.000Z' });
  expect(mockIo.to).toHaveBeenCalledWith(conversationRoom('c2'));
  expect(emit).toHaveBeenCalledWith('message:read', expect.objectContaining({ conversationId: 'c2' }));
});
