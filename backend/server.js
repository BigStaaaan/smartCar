const app = require('./src/app');
const environment = require('./src/config/environment');
const initDatabase = require('./src/config/init-database');

initDatabase()
  .then(() => {
    app.listen(environment.port, () => {
      console.log(`SmartCar API listening on port ${environment.port}`);
    });
  })
  .catch((error) => {
    console.error('Failed to initialize MySQL database:', error);
    process.exit(1);
  });
