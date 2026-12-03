const sequelize = require('../src/config/database');
const { User } = require('../src/services/authentication/authentication.service');
const Vehicle = require('../src/models/vehicle');
const Trip = require('../src/models/trip');
const { VerificationAudit } = require('../src/modules/university-verification/verification.service');
const { decideVehicle, listVehicles } = require('../src/modules/admin/admin.service');

afterEach(() => jest.restoreAllMocks());

test.each(['APPROVED', 'REJECTED'])(
  'locks the vehicle and only cancels its published trips on %s',
  async (decision) => {
    const transaction = { LOCK: { UPDATE: 'UPDATE' } };
    const vehicle = {
      id: 'vehicle-id',
      owner: { firebaseUid: 'owner-id' },
      update: jest.fn(async (changes) => Object.assign(vehicle, changes)),
    };
    jest.spyOn(sequelize, 'transaction').mockImplementation(async (operation) => operation(transaction));
    jest.spyOn(User, 'findOne').mockResolvedValue({ id: 'admin-id' });
    const find = jest.spyOn(Vehicle, 'findByPk').mockResolvedValue(vehicle);
    const cancel = jest.spyOn(Trip, 'update').mockResolvedValue([2]);
    const audit = jest.spyOn(VerificationAudit, 'create').mockResolvedValue({});

    await expect(decideVehicle(vehicle.id, 'admin-uid', decision, 'Photo illisible'))
      .resolves.toMatchObject({ id: vehicle.id, verificationStatus: decision });
    expect(find).toHaveBeenCalledWith(vehicle.id, expect.objectContaining({
      transaction, lock: transaction.LOCK.UPDATE,
    }));
    expect(vehicle.update).toHaveBeenCalledWith(expect.objectContaining({
      verificationStatus: decision, reviewedBy: 'admin-id',
    }), { transaction });
    expect(audit).toHaveBeenCalledWith(expect.objectContaining({ action: decision }), { transaction });
    if (decision === 'REJECTED') {
      expect(cancel).toHaveBeenCalledWith({ status: 'cancelled' }, {
        where: { vehicleId: vehicle.id, status: 'published' }, transaction,
      });
      expect(find.mock.invocationCallOrder[0]).toBeLessThan(cancel.mock.invocationCallOrder[0]);
    } else {
      expect(cancel).not.toHaveBeenCalled();
    }
  },
);

test('lists only recognized document categories, including legacy registration', async () => {
  jest.spyOn(Vehicle, 'findAll').mockResolvedValue([
    { id: 'new', documentKeys: '{"licenseFront":"private","unknown":"hidden"}', registrationPhotoKey: 'legacy' },
    { id: 'empty' },
  ]);

  const results = await listVehicles();
  expect(results.map(({ documentKinds }) => documentKinds))
    .toEqual([['registrationFront', 'licenseFront'], []]);
  for (const vehicle of results) {
    expect(vehicle).not.toHaveProperty('documentKeys');
    expect(vehicle).not.toHaveProperty('registrationPhotoKey');
  }
});
