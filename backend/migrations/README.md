# Database migrations

Migration files use Sequelize CLI conventions (`up(queryInterface, Sequelize)` and `down`) and are ordered by filename. The runtime runner tracks Dev4 migrations dated `20261203` and later in `dev4_migration_history`; it obtains a MySQL advisory lock so only one runner applies changes at a time.

Commands (from `backend/`):

- Existing database upgrade: `npm run db:migrate` applies pending Dev4 migrations.
- Fresh install: configure `MYSQL_URL` (or `DATABASE_URL`) for a MySQL account allowed to create the database, then run `npm start`. Startup initializes the legacy application tables first and applies Dev4 migrations in order. `npm run db:migrate` can then be used to verify the Dev4 schema is current.

Do not run migrations against a shared or production database without a backup and deployment approval. MySQL implicitly commits DDL; if a migration fails after some DDL has succeeded, the runner does not record it, but an operator must inspect the partial schema and repair it before retrying. Mock runner tests do not prove MySQL DDL rollback or upgrade compatibility.

The original base application schema continues to be initialized by existing Sequelize model synchronization. The versioned runner is authoritative for the Dev4 schema only; converting legacy base tables to migrations requires a separately validated baseline/adoption migration.

The canonical entity and constraint design is documented in [DATABASE_SCHEMA.md](../../docs/DATABASE_SCHEMA.md).
