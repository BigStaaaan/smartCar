const { randomUUID } = require('node:crypto');

const vehicles = new Map();
const files = new Map();

function list(ownerId) {
  return [...vehicles.values()].filter((vehicle) => vehicle.ownerId === ownerId);
}

function find(ownerId, id) {
  const vehicle = vehicles.get(id);
  return vehicle?.ownerId === ownerId ? vehicle : undefined;
}

function create(ownerId, details, documentsOrId = {}) {
  const id = typeof documentsOrId === 'string' ? documentsOrId : randomUUID();
  const documents = typeof documentsOrId === 'string' ? {} : documentsOrId;
  files.set(id, documents);
  const vehicle = { ...details, id, ownerId, documentKinds: Object.keys(documents) };
  vehicles.set(vehicle.id, vehicle);
  return vehicle;
}

function update(ownerId, id, changes) {
  const vehicle = find(ownerId, id);
  if (!vehicle) return undefined;
  const updated = { ...vehicle, ...changes, id, ownerId };
  vehicles.set(id, updated);
  return updated;
}

function remove(ownerId, id) {
  return find(ownerId, id) ? vehicles.delete(id) : false;
}

function readDocument(id, kind, ownerId) {
  const row = ownerId === undefined ? vehicles.get(id) : find(ownerId, id);
  return row ? files.get(id)?.[kind] : null;
}

module.exports = { list, find, create, update, remove, readDocument };
