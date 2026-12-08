'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { QueryTypes } = require('sequelize');
const defaultSequelize = require('./database');

const LOCK_NAME = 'smartcar:dev4:migrations';
const DEV4_PREFIX = /^2026120[34]\d{6}-.*\.js$/;

function migrationFiles(directory) {
  return fs.readdirSync(directory)
    .filter((name) => DEV4_PREFIX.test(name))
    .sort((a, b) => a.localeCompare(b));
}

async function runMigrations({ sequelize = defaultSequelize, directory = path.resolve(__dirname, '../../migrations'), logger = console } = {}) {
  const queryInterface = sequelize.getQueryInterface();
  let locked = false;
  try {
    const lockRows = await sequelize.query('SELECT GET_LOCK(:name, 30) AS acquired', {
      replacements: { name: LOCK_NAME }, type: QueryTypes.SELECT,
    });
    locked = Number(lockRows[0]?.acquired) === 1;
    if (!locked) throw new Error('Could not acquire the database migration lock within 30 seconds.');

    await sequelize.query(`CREATE TABLE IF NOT EXISTS dev4_migration_history (
      name VARCHAR(255) NOT NULL PRIMARY KEY,
      applied_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`);

    const appliedRows = await sequelize.query('SELECT name FROM dev4_migration_history', { type: QueryTypes.SELECT });
    const applied = new Set(appliedRows.map((row) => row.name));
    const files = migrationFiles(directory);
    for (const name of files) {
      if (applied.has(name)) continue;
      const migration = require(path.join(directory, name));
      if (typeof migration.up !== 'function') throw new Error(`Migration ${name} does not export up(queryInterface).`);
      logger.info?.(`Applying ${name}`);
      try {
        // MySQL commits DDL implicitly. Keep the migration and history insert ordered;
        // transactions still protect migrations on dialects whose DDL is transactional.
        if (sequelize.getDialect() === 'mysql') {
          await migration.up(queryInterface, sequelize.Sequelize || require('sequelize'));
          await sequelize.query('INSERT INTO dev4_migration_history (name) VALUES (:name)', { replacements: { name } });
        } else {
          await sequelize.transaction(async (transaction) => {
            await migration.up(queryInterface, sequelize.Sequelize || require('sequelize'), { transaction });
            await sequelize.query('INSERT INTO dev4_migration_history (name) VALUES (:name)', { replacements: { name }, transaction });
          });
        }
        applied.add(name);
      } catch (error) {
        throw new Error(`Migration ${name} failed; it was not recorded as applied. Inspect partial MySQL DDL before retrying.`, { cause: error });
      }
    }
    return { applied: files.filter((name) => applied.has(name)), pending: [] };
  } finally {
    if (locked) await sequelize.query('SELECT RELEASE_LOCK(:name)', { replacements: { name: LOCK_NAME } });
  }
}

module.exports = { migrationFiles, runMigrations };
