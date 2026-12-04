const repository = require('../../repositories/notifications/notifications.repository');

async function registerToken(req, res) {
  const result = await repository.registerToken(
    req.user.uid,
    req.body.token,
    req.body.platform || null,
  );
  if (!result) return res.status(404).json({ error: 'SmartCar user profile not found' });
  return res.status(200).json(result);
}

async function unregisterToken(req, res) {
  const removed = await repository.unregisterToken(req.user.uid, req.body.token);
  return res.json({ removed });
}

async function list(req, res) {
  const notifications = await repository.list(req.user.uid);
  if (!notifications) return res.status(404).json({ error: 'SmartCar user profile not found' });
  return res.json({ notifications });
}

async function markRead(req, res) {
  const notification = await repository.markRead(req.user.uid, req.params.id);
  if (!notification) return res.status(404).json({ error: 'Notification not found' });
  return res.json(notification);
}

module.exports = { registerToken, unregisterToken, list, markRead };
