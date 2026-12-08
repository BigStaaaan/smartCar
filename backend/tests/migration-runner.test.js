'use strict';

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { runMigrations } = require('../src/config/migration-runner');

function harness() {
  const history = new Set();
  const calls = [];
  const sequelize = {
    getDialect: () => 'mysql',
    getQueryInterface: () => ({}),
    async query(sql, options = {}) {
      if (sql.includes('GET_LOCK')) return [{ acquired: 1 }];
      if (sql.includes('RELEASE_LOCK')) return [];
      if (sql.includes('SELECT name FROM')) return [...history].map((name) => ({ name }));
      if (sql.includes('INSERT INTO dev4_migration_history')) history.add(options.replacements.name);
      return [];
    },
  };
  return { sequelize, history, calls };
}

function tempMigrations(files) {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'smartcar-migrations-'));
  for (const [name, body] of Object.entries(files)) fs.writeFileSync(path.join(directory, name), body);
  return directory;
}

afterEach(() => jest.restoreAllMocks());

test('applies pending migrations in filename order and records them once', async () => {
  const directory = tempMigrations({
    '20261204000200-second.js': "module.exports={up:async()=>global.__migrationOrder.push('second')};",
    '20261203000100-first.js': "module.exports={up:async()=>global.__migrationOrder.push('first')};",
  });
  const h = harness();
  global.__migrationOrder = [];
  try {
    await runMigrations({ ...h, directory, logger: {} });
    await runMigrations({ ...h, directory, logger: {} });
    expect(global.__migrationOrder).toEqual(['first', 'second']);
    expect([...h.history]).toEqual(['20261203000100-first.js', '20261204000200-second.js']);
  } finally {
    delete global.__migrationOrder;
    fs.rmSync(directory, { recursive: true, force: true });
  }
});

test('does not record a failed migration and retries it next run', async () => {
  const directory = tempMigrations({
    '20261203000100-retry.js': "module.exports={up:async()=>{global.__attempts++;if(global.__attempts===1) throw Error('broken')}};",
  });
  const h = harness();
  global.__attempts = 0;
  try {
    await expect(runMigrations({ ...h, directory, logger: {} })).rejects.toThrow(/not recorded as applied/);
    expect(h.history.size).toBe(0);
    await runMigrations({ ...h, directory, logger: {} });
    expect(h.history.size).toBe(1);
    expect(global.__attempts).toBe(2);
  } finally {
    delete global.__attempts;
    fs.rmSync(directory, { recursive: true, force: true });
  }
});

test('fails closed when another runner owns the MySQL advisory lock', async () => {
  const h = harness();
  const directory = tempMigrations({});
  h.sequelize.query = async (sql) => sql.includes('GET_LOCK') ? [{ acquired: 0 }] : [];
  try {
    await expect(runMigrations({ ...h, directory, logger: {} })).rejects.toThrow(/migration lock/);
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
});
