const adminService = require('./admin.service');

async function getOverview(_req, res) {
  const overview = await adminService.getOverview();
  return res.json(overview);
}

async function getActivityAnalytics(req, res) {
  const analytics = await adminService.getActivityAnalytics(req.query);
  return res.json(analytics);
}

async function listUsers(req, res) {
  const { items, pagination } = await adminService.listUsers(req.query);
  return res.json({ users: items, pagination });
}

async function updateUserStatus(req, res) {
  const result = await adminService.updateUserStatus(
    req.params.firebaseUid,
    req.user.uid,
    req.body.status,
    req.body.reason,
  );
  return res.json(result);
}

async function listVehicles(req, res) {
  const { items, pagination } = await adminService.listVehicles(req.query);
  return res.json({ vehicles: items, pagination });
}

async function decideVehicle(req, res) {
  const result = await adminService.decideVehicle(
    req.params.id,
    req.user.uid,
    req.body.decision,
    req.body.reason,
  );
  return res.json(result);
}

async function listTrips(req, res) {
  const { items, pagination } = await adminService.listTrips(req.query);
  return res.json({ trips: items, pagination });
}

async function cancelTrip(req, res) {
  const result = await adminService.cancelTrip(
    req.params.id,
    req.user.uid,
    req.body.reason,
  );
  return res.json(result);
}

async function listActivityLogs(req, res) {
  const logs = await adminService.listActivityLogs(req.query);
  return res.json({ logs });
}

module.exports = {
  getOverview,
  getActivityAnalytics,
  listUsers,
  updateUserStatus,
  listVehicles,
  decideVehicle,
  listTrips,
  cancelTrip,
  listActivityLogs,
};
