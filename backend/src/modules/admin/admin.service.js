const { Op } = require('sequelize');
const sequelize = require('../../config/database');
const { User } = require('../../services/authentication/authentication.service');
const Vehicle = require('../../models/vehicle');
const { vehicleDocumentKinds } = require('../../models/vehicle-document-kinds');
const Trip = require('../../models/trip');
const Booking = require('../../models/booking');
const {
  UniversityVerificationRequest,
  VerificationAudit,
} = require('../university-verification/verification.service');

async function getOverview() {
  const [
    totalUsers,
    activeUsers,
    pendingUsers,
    suspendedUsers,
    totalVerifications,
    pendingVerifications,
    approvedVerifications,
    declinedVerifications,
    totalVehicles,
    pendingVehicles,
    approvedVehicles,
    rejectedVehicles,
    totalTrips,
    publishedTrips,
    inProgressTrips,
    completedTrips,
    cancelledTrips,
    totalBookings,
    recentAudits,
  ] = await Promise.all([
    User.count(),
    User.count({ where: { status: 'ACTIVE' } }),
    User.count({ where: { status: 'PENDING' } }),
    User.count({ where: { status: 'SUSPENDED' } }),
    UniversityVerificationRequest.count(),
    UniversityVerificationRequest.count({ where: { status: 'pending' } }),
    UniversityVerificationRequest.count({ where: { status: 'approved' } }),
    UniversityVerificationRequest.count({ where: { status: 'declined' } }),
    Vehicle.count(),
    Vehicle.count({ where: { verificationStatus: 'PENDING' } }),
    Vehicle.count({ where: { verificationStatus: 'APPROVED' } }),
    Vehicle.count({ where: { verificationStatus: 'REJECTED' } }),
    Trip.count(),
    Trip.count({ where: { status: 'published' } }),
    Trip.count({ where: { status: 'in_progress' } }),
    Trip.count({ where: { status: 'completed' } }),
    Trip.count({ where: { status: 'cancelled' } }),
    Booking.count().catch(() => 0),
    VerificationAudit.findAll({ order: [['created_at', 'DESC']], limit: 15 }),
  ]);

  return {
    users: { total: totalUsers, active: activeUsers, pending: pendingUsers, suspended: suspendedUsers },
    verifications: {
      total: totalVerifications,
      pending: pendingVerifications,
      approved: approvedVerifications,
      declined: declinedVerifications,
    },
    vehicles: { total: totalVehicles, pending: pendingVehicles, approved: approvedVehicles, rejected: rejectedVehicles },
    trips: {
      total: totalTrips,
      published: publishedTrips,
      inProgress: inProgressTrips,
      completed: completedTrips,
      cancelled: cancelledTrips,
    },
    bookings: { total: totalBookings },
    recentActivity: recentAudits.map((a) => ({
      id: a.id,
      firebaseUid: a.firebaseUid,
      action: a.action,
      actorUid: a.actorUid,
      reason: a.reason,
      createdAt: a.createdAt,
    })),
  };
}

async function listUsers({ status, verificationStatus, accountType, search } = {}) {
  const where = {};
  if (status && status !== 'ALL') where.status = status.toUpperCase();
  if (verificationStatus && verificationStatus !== 'ALL') {
    where.verificationStatus = verificationStatus.toUpperCase();
  }
  if (accountType && accountType !== 'ALL') {
    where.accountType = accountType.toUpperCase();
  }
  if (search && String(search).trim()) {
    const q = `%${String(search).trim()}%`;
    where[Op.or] = [
      { fullName: { [Op.like]: q } },
      { email: { [Op.like]: q } },
      { universityEmail: { [Op.like]: q } },
      { university: { [Op.like]: q } },
    ];
  }

  const users = await User.findAll({ where, order: [['created_at', 'DESC']], limit: 200 });
  return users.map((u) => ({
    id: u.id,
    firebaseUid: u.firebaseUid,
    fullName: u.fullName,
    email: u.email,
    universityEmail: u.universityEmail,
    accountType: u.accountType,
    university: u.university,
    faculty: u.faculty,
    role: u.role,
    activeMode: u.activeMode,
    verificationStatus: u.verificationStatus,
    universityVerified: u.universityVerified,
    status: u.status,
    createdAt: u.createdAt,
  }));
}

async function updateUserStatus(firebaseUid, actorUid, nextStatus, reason) {
  const normalized = String(nextStatus || '').trim().toUpperCase();
  if (!['SUSPENDED', 'ACTIVE'].includes(normalized)) {
    const error = new Error('Status must be SUSPENDED or ACTIVE.');
    error.statusCode = 400;
    throw error;
  }
  if (normalized === 'SUSPENDED' && !String(reason || '').trim()) {
    const error = new Error('A suspension reason is required.');
    error.statusCode = 400;
    throw error;
  }

  const user = await User.findOne({ where: { firebaseUid } });
  if (!user) {
    const error = new Error('User not found.');
    error.statusCode = 404;
    throw error;
  }

  const finalStatus = normalized === 'SUSPENDED'
    ? 'SUSPENDED'
    : (user.universityVerified ? 'ACTIVE' : 'PENDING');

  await sequelize.transaction(async (transaction) => {
    await user.update({ status: finalStatus }, { transaction });
    await VerificationAudit.create({
      firebaseUid,
      action: normalized === 'SUSPENDED' ? 'REJECTED' : 'APPROVED',
      actorUid,
      reason: normalized === 'SUSPENDED'
        ? `Account suspended: ${String(reason).trim()}`
        : 'Account reactivated by Admin',
    }, { transaction });
  });

  return {
    firebaseUid: user.firebaseUid,
    status: finalStatus,
    verificationStatus: user.verificationStatus,
  };
}

async function listVehicles({ status, search } = {}) {
  const where = {};
  if (status && status !== 'ALL') where.verificationStatus = status.toUpperCase();
  const vehicles = await Vehicle.findAll({
    where,
    include: [{ model: User, as: 'owner', attributes: ['id', 'firebaseUid', 'fullName', 'email'] }],
    order: [['createdAt', 'DESC']],
    limit: 200,
  });

  let rows = vehicles.map((v) => {
    const keys = typeof v.documentKeys === 'string' ? JSON.parse(v.documentKeys) : v.documentKeys;
    const documentKinds = vehicleDocumentKinds.filter((kind) =>
      Boolean(keys?.[kind] || (kind === 'registrationFront' && v.registrationPhotoKey)));
    return {
      id: v.id,
      make: v.make,
      model: v.model,
      color: v.color,
      year: v.year,
      registrationNumber: v.registrationNumber,
      documentKinds,
      passengerCapacity: v.passengerCapacity,
      verificationStatus: v.verificationStatus,
      rejectionReason: v.rejectionReason,
      reviewedAt: v.reviewedAt,
      createdAt: v.createdAt,
      owner: v.owner
        ? { id: v.owner.id, firebaseUid: v.owner.firebaseUid, fullName: v.owner.fullName, email: v.owner.email }
        : null,
    };
  });

  if (search && String(search).trim()) {
    const q = String(search).trim().toLowerCase();
    rows = rows.filter((r) =>
      [r.make, r.model, r.registrationNumber, r.owner?.fullName, r.owner?.email]
        .filter(Boolean)
        .some((val) => val.toLowerCase().includes(q)),
    );
  }
  return rows;
}

async function decideVehicle(vehicleId, actorUid, decision, reason) {
  const normalized = String(decision || '').trim().toUpperCase();
  if (!['APPROVED', 'REJECTED'].includes(normalized)) {
    const error = new Error('Decision must be APPROVED or REJECTED.');
    error.statusCode = 400;
    throw error;
  }
  if (normalized === 'REJECTED' && !String(reason || '').trim()) {
    const error = new Error('A rejection reason is required.');
    error.statusCode = 400;
    throw error;
  }

  const adminUser = await User.findOne({ where: { firebaseUid: actorUid } });
  const vehicle = await sequelize.transaction(async (transaction) => {
    const vehicle = await Vehicle.findByPk(vehicleId, {
      include: [{ model: User, as: 'owner', attributes: ['firebaseUid'] }],
      transaction,
      lock: transaction.LOCK.UPDATE,
    });
    if (!vehicle) {
      const error = new Error('Vehicle not found.');
      error.statusCode = 404;
      throw error;
    }
    const now = new Date();
    await vehicle.update({
      verificationStatus: normalized,
      reviewedAt: now,
      reviewedBy: adminUser?.id || null,
      rejectionReason: normalized === 'REJECTED' ? String(reason).trim() : null,
    }, { transaction });

    if (normalized === 'REJECTED') {
      await Trip.update({ status: 'cancelled' }, {
        where: { vehicleId: vehicle.id, status: 'published' },
        transaction,
      });
    }

    if (vehicle.owner?.firebaseUid) {
      await VerificationAudit.create({
        firebaseUid: vehicle.owner.firebaseUid,
        action: normalized,
        actorUid,
        reason: `Vehicle ${vehicle.registrationNumber}: ${normalized === 'REJECTED' ? String(reason).trim() : 'Approved'}`,
      }, { transaction });
    }
    return vehicle;
  });

  return {
    id: vehicle.id,
    verificationStatus: vehicle.verificationStatus,
    rejectionReason: vehicle.rejectionReason,
    reviewedAt: vehicle.reviewedAt,
  };
}

async function listTrips({ status, search } = {}) {
  const where = {};
  if (status && status !== 'ALL') where.status = status.toLowerCase();
  const trips = await Trip.findAll({
    where,
    include: [
      { model: User, as: 'driver', attributes: ['id', 'firebaseUid', 'fullName', 'email'] },
      { model: Vehicle, as: 'vehicle', attributes: ['id', 'make', 'model', 'registrationNumber'] },
    ],
    order: [['departureAt', 'DESC']],
    limit: 200,
  });

  let rows = trips.map((t) => ({
    id: t.id,
    origin: t.origin,
    destination: t.destination,
    departureAt: t.departureAt,
    seats: t.seats,
    contributionDh: t.contributionDh,
    status: t.status,
    createdAt: t.createdAt,
    driver: t.driver ? { fullName: t.driver.fullName, email: t.driver.email, firebaseUid: t.driver.firebaseUid } : null,
    vehicle: t.vehicle ? { make: t.vehicle.make, model: t.vehicle.model, registrationNumber: t.vehicle.registrationNumber } : null,
  }));

  if (search && String(search).trim()) {
    const q = String(search).trim().toLowerCase();
    rows = rows.filter((r) =>
      [r.origin, r.destination, r.driver?.fullName, r.vehicle?.registrationNumber]
        .filter(Boolean)
        .some((val) => val.toLowerCase().includes(q)),
    );
  }
  return rows;
}

async function cancelTrip(tripId, actorUid, reason) {
  if (!String(reason || '').trim()) {
    const error = new Error('A cancellation reason is required.');
    error.statusCode = 400;
    throw error;
  }
  const trip = await Trip.findByPk(tripId, {
    include: [{ model: User, as: 'driver', attributes: ['firebaseUid'] }],
  });
  if (!trip) {
    const error = new Error('Trip not found.');
    error.statusCode = 404;
    throw error;
  }

  await sequelize.transaction(async (transaction) => {
    await trip.update({ status: 'cancelled' }, { transaction });
    if (trip.driver?.firebaseUid) {
      await VerificationAudit.create({
        firebaseUid: trip.driver.firebaseUid,
        action: 'REJECTED',
        actorUid,
        reason: `Trip ${trip.id} cancelled by Admin: ${String(reason).trim()}`,
      }, { transaction });
    }
  });

  return { id: trip.id, status: 'cancelled' };
}

async function listActivityLogs({ limit = 100 } = {}) {
  const logs = await VerificationAudit.findAll({
    order: [['created_at', 'DESC']],
    limit: Math.min(Number(limit) || 100, 300),
  });

  const uids = Array.from(
    new Set(
      logs
        .flatMap((l) => [l.firebaseUid, l.actorUid])
        .filter(Boolean),
    ),
  );

  const users = uids.length
    ? await User.findAll({
        where: { firebaseUid: { [Op.in]: uids } },
        attributes: [
          'id',
          'firebaseUid',
          'fullName',
          'email',
          'universityEmail',
          'accountType',
          'university',
          'faculty',
          'role',
          'systemRole',
          'status',
          'verificationStatus',
        ],
      })
    : [];

  const userMap = new Map(users.map((u) => [u.firebaseUid, u]));

  return logs.map((l) => {
    const target = userMap.get(l.firebaseUid);
    const actor = l.actorUid ? userMap.get(l.actorUid) : null;
    return {
      id: l.id,
      firebaseUid: l.firebaseUid,
      action: l.action,
      actorUid: l.actorUid,
      reason: l.reason,
      createdAt: l.createdAt,
      targetUser: target
        ? {
            id: target.id,
            fullName: target.fullName,
            email: target.email,
            universityEmail: target.universityEmail,
            accountType: target.accountType,
            university: target.university,
            faculty: target.faculty,
            role: target.role,
            systemRole: target.systemRole,
            status: target.status,
            verificationStatus: target.verificationStatus,
          }
        : null,
      actorUser: actor
        ? {
            fullName: actor.fullName,
            email: actor.email,
            systemRole: actor.systemRole,
          }
        : null,
    };
  });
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
