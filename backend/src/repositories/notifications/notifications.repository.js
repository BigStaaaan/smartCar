const Notification = require('../../models/notification');
const DeviceToken = require('../../models/device-token');
const { findOwnerId } = require('../driver-owner');

async function registerToken(firebaseUid, token, platform = null) {
  const userId = await findOwnerId(firebaseUid);
  if (!userId) return null;
  const [record, created] = await DeviceToken.findOrCreate({
    where: { token },
    defaults: { userId, token, platform },
  });
  if (!created && (record.userId !== userId || record.platform !== platform)) {
    await record.update({ userId, platform });
  }
  return { id: record.id, platform };
}

async function unregisterToken(firebaseUid, token) {
  const userId = await findOwnerId(firebaseUid);
  if (!userId) return false;
  const record = await DeviceToken.findOne({ where: { token, userId } });
  if (!record) return false;
  await record.destroy();
  return true;
}

async function list(firebaseUid) {
  const userId = await findOwnerId(firebaseUid);
  if (!userId) return null;
  const rows = await Notification.findAll({
    where: { userId },
    order: [['createdAt', 'DESC']],
  });
  return rows.map((row) => ({
    id: row.id,
    title: row.title,
    body: row.body,
    data: row.data,
    readAt: row.readAt,
    createdAt: row.createdAt,
  }));
}

async function markRead(firebaseUid, notificationId) {
  const userId = await findOwnerId(firebaseUid);
  if (!userId) return null;
  const notification = await Notification.findOne({
    where: { id: notificationId, userId },
  });
  if (!notification) return null;
  if (!notification.readAt) await notification.update({ readAt: new Date() });
  return {
    id: notification.id,
    readAt: notification.readAt || notification.updatedAt,
  };
}

module.exports = { registerToken, unregisterToken, list, markRead };
