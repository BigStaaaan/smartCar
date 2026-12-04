jest.mock('../src/models/notification', () => ({
  findAll: jest.fn(),
  findOne: jest.fn(),
}));
jest.mock('../src/models/device-token', () => ({
  findOrCreate: jest.fn(),
  findOne: jest.fn(),
  destroy: jest.fn(),
}));
jest.mock('../src/repositories/driver-owner', () => ({
  findOwnerId: jest.fn(async (uid) => uid === 'known-user' ? 'db-user-1' : null),
}));

const Notification = require('../src/models/notification');
const DeviceToken = require('../src/models/device-token');
const repository = require('../src/repositories/notifications/notifications.repository');

beforeEach(() => jest.clearAllMocks());

test('registers separate tokens for devices and returns no record for unknown Firebase users', async () => {
  DeviceToken.findOrCreate.mockResolvedValue([{ id: 'device-1', userId: 'db-user-1', platform: 'ios' }, true]);
  expect(await repository.registerToken('known-user', 'fcm-1', 'ios'))
    .toEqual({ id: 'device-1', platform: 'ios' });
  expect(DeviceToken.findOrCreate).toHaveBeenCalledWith(expect.objectContaining({
    where: { token: 'fcm-1' },
    defaults: { userId: 'db-user-1', token: 'fcm-1', platform: 'ios' },
  }));
  expect(await repository.registerToken('unknown-user', 'fcm-2')).toBeNull();
  expect(DeviceToken.findOrCreate).toHaveBeenCalledTimes(1);
});

test('unregisters only the token owned by the authenticated user', async () => {
  DeviceToken.findOne.mockResolvedValue(null);
  expect(await repository.unregisterToken('known-user', 'someone-elses-token')).toBe(false);
  expect(DeviceToken.findOne).toHaveBeenCalledWith({
    where: { token: 'someone-elses-token', userId: 'db-user-1' },
  });
  const destroy = jest.fn();
  DeviceToken.findOne.mockResolvedValue({ destroy });
  expect(await repository.unregisterToken('known-user', 'own-token')).toBe(true);
  expect(destroy).toHaveBeenCalledTimes(1);
});

test('lists and marks read only notifications owned by the mapped user', async () => {
  const row = { id: 'n1', title: 'Trip', body: 'Updated', data: {}, readAt: null, createdAt: new Date(0), update: jest.fn(async function (values) { this.readAt = values.readAt; }) };
  Notification.findAll.mockResolvedValue([row]);
  expect(await repository.list('known-user')).toMatchObject([{ id: 'n1', title: 'Trip' }]);
  expect(Notification.findAll).toHaveBeenCalledWith(expect.objectContaining({ where: { userId: 'db-user-1' } }));
  Notification.findOne.mockResolvedValue(row);
  expect(await repository.markRead('known-user', 'n1')).toMatchObject({ id: 'n1' });
  expect(Notification.findOne).toHaveBeenCalledWith({ where: { id: 'n1', userId: 'db-user-1' } });
  expect(row.update).toHaveBeenCalledTimes(1);
  expect(await repository.list('unknown-user')).toBeNull();
});
