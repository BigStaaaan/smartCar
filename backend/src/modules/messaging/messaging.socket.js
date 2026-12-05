const { Server } = require('socket.io');
const firebase = require('../../config/firebase');
const messagingRepository = require('../../repositories/messaging/messaging.repository');

function conversationRoom(conversationId) {
  return `messaging:conversation:${conversationId}`;
}

function attachMessagingSocket(httpServer) {
  const io = new Server(httpServer, { cors: { origin: true, credentials: true } });

  io.use(async (socket, next) => {
    const token = socket.handshake.auth?.token;
    if (typeof token !== 'string' || !token) {
      return next(new Error('Authentication token required'));
    }
    try {
      const decoded = await firebase.auth().verifyIdToken(token);
      socket.data.firebaseUid = decoded.uid;
      return next();
    } catch (_) {
      return next(new Error('Invalid authentication token'));
    }
  });

  io.on('connection', (socket) => {
    socket.on('conversation:join', async (payload, acknowledge) => {
      const reply = typeof acknowledge === 'function' ? acknowledge : () => {};
      const conversationId = payload?.conversationId;
      if (typeof conversationId !== 'string' || !conversationId) {
        return reply({ ok: false, error: 'conversationId is required' });
      }
      try {
        const allowed = await messagingRepository.canAccessConversation(
          socket.data.firebaseUid,
          conversationId,
        );
        if (!allowed) return reply({ ok: false, error: 'Conversation not found' });
        await socket.join(conversationRoom(conversationId));
        return reply({ ok: true });
      } catch (_) {
        return reply({ ok: false, error: 'Could not join conversation' });
      }
    });

    socket.on('conversation:leave', (payload) => {
      const conversationId = payload?.conversationId;
      if (typeof conversationId === 'string' && conversationId) {
        socket.leave(conversationRoom(conversationId));
      }
    });
  });

  return io;
}

function emitNewMessage(io, message) {
  io?.to(conversationRoom(message.conversationId)).emit('message:new', message);
}

function emitReadReceipt(io, receipt) {
  io?.to(conversationRoom(receipt.conversationId)).emit('message:read', receipt);
}

module.exports = { attachMessagingSocket, emitNewMessage, emitReadReceipt, conversationRoom };