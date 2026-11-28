const mysql = require('mysql2/promise');
const sequelize = require('./database');
const environment = require('./environment');
const { User } = require('../services/authentication/authentication.service');
const Vehicle = require('../models/vehicle');
const Trip = require('../models/trip');
const verificationService = require('../modules/university-verification/verification.service');

async function ensureDatabaseExists() {
  const rawUrl = environment.databaseUrl || 'mysql://root:@127.0.0.1:3306/smartcar';
  const parsed = new URL(rawUrl);
  const dbName = parsed.pathname.replace(/^\//, '') || 'smartcar';
  const connection = await mysql.createConnection({
    host: parsed.hostname,
    port: Number(parsed.port || 3306),
    user: decodeURIComponent(parsed.username || 'root'),
    password: decodeURIComponent(parsed.password || ''),
  });
  try {
    await connection.query(`CREATE DATABASE IF NOT EXISTS \`${dbName}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`);
  } finally {
    await connection.end();
  }
}

async function initDatabase() {
  await ensureDatabaseExists();
  await sequelize.authenticate();

  await User.sync();
  await Vehicle.sync();
  await Trip.sync();
  await verificationService.University.sync();
  await verificationService.UniversityVerificationRequest.sync({ alter: true });
  await verificationService.UniversityEmailChallenge.sync({ alter: true });
  await verificationService.VerificationAudit.sync();
  await verificationService.listUniversities();

  console.log('MySQL database and all SmartCar tables initialized.');
}

module.exports = initDatabase;
