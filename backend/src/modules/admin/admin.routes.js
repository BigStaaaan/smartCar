const express = require('express');
const authenticate = require('../../middlewares/auth.middleware');
const asyncHandler = require('../../utils/async-handler');
const controller = require('./admin.controller');
const { adminDocument } = require('../../controllers/vehicles/vehicles.controller');

const router = express.Router();

router.use(authenticate, authenticate.requireAdmin);

router.get('/overview', asyncHandler(controller.getOverview));
router.get('/analytics', asyncHandler(controller.getActivityAnalytics));
router.get('/users', asyncHandler(controller.listUsers));
router.patch('/users/:firebaseUid/status', asyncHandler(controller.updateUserStatus));
router.get('/vehicles/:id/documents/:kind', asyncHandler(adminDocument));
router.get('/vehicles', asyncHandler(controller.listVehicles));
router.post('/vehicles/:id/decision', asyncHandler(controller.decideVehicle));
router.get('/trips', asyncHandler(controller.listTrips));
router.post('/trips/:id/cancel', asyncHandler(controller.cancelTrip));
router.get('/activity-logs', asyncHandler(controller.listActivityLogs));

module.exports = router;
