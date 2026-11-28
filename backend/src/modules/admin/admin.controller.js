const adminService = require('./admin.service');

async function getOverview(_req, res) {
  const overview = await adminService.getOverview();
  return res.json(overview);
}

async function listUsers(req, res) {
  const users = await adminService.listUsers(req.query);
  return res.json({ users });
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
  const vehicles = await adminService.listVehicles(req.query);
  return res.json({ vehicles });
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
  const trips = await adminService.listTrips(req.query);
  return res.json({ trips });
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
  listUsers,
  updateUserStatus,
  listVehicles,
  decideVehicle,
  listTrips,
  cancelTrip,
  listActivityLogs,
};
