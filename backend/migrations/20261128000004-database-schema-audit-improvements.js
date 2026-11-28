'use strict';

module.exports = {
  async up(queryInterface, Sequelize) {
    await queryInterface.addColumn('users', 'university_email', {
      type: Sequelize.STRING(255),
      allowNull: true,
    });
    await queryInterface.addColumn('users', 'university_email_verified', {
      type: Sequelize.BOOLEAN,
      allowNull: false,
      defaultValue: false,
    });
    await queryInterface.addColumn('users', 'university_email_verified_at', {
      type: Sequelize.DATE,
      allowNull: true,
    });
    await queryInterface.addColumn('users', 'system_role', {
      type: Sequelize.ENUM('USER', 'ADMIN'),
      allowNull: false,
      defaultValue: 'USER',
    });

    await queryInterface.addColumn('vehicles', 'reviewed_at', {
      type: Sequelize.DATE,
      allowNull: true,
    });
    await queryInterface.addColumn('vehicles', 'reviewed_by', {
      type: Sequelize.UUID,
      allowNull: true,
    });
    await queryInterface.addColumn('vehicles', 'rejection_reason', {
      type: Sequelize.TEXT,
      allowNull: true,
    });

    await queryInterface.changeColumn('trips', 'contribution_dh', {
      type: Sequelize.DECIMAL(8, 2),
      allowNull: true,
    });

    await queryInterface.createTable('bookings', {
      id: {
        type: Sequelize.UUID,
        defaultValue: Sequelize.UUIDV4,
        primaryKey: true,
        allowNull: false,
      },
      trip_id: {
        type: Sequelize.UUID,
        allowNull: false,
        references: { model: 'trips', key: 'id' },
        onUpdate: 'RESTRICT',
        onDelete: 'RESTRICT',
      },
      passenger_id: {
        type: Sequelize.UUID,
        allowNull: false,
        references: { model: 'users', key: 'id' },
        onUpdate: 'RESTRICT',
        onDelete: 'RESTRICT',
      },
      seats_booked: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
      },
      status: {
        type: Sequelize.ENUM('PENDING', 'CONFIRMED', 'CANCELLED', 'COMPLETED'),
        allowNull: false,
        defaultValue: 'PENDING',
      },
      created_at: {
        type: Sequelize.DATE(3),
        allowNull: false,
      },
      updated_at: {
        type: Sequelize.DATE(3),
        allowNull: false,
      },
    });
  },

  async down(queryInterface) {
    await queryInterface.dropTable('bookings');
    await queryInterface.removeColumn('vehicles', 'rejection_reason');
    await queryInterface.removeColumn('vehicles', 'reviewed_by');
    await queryInterface.removeColumn('vehicles', 'reviewed_at');
    await queryInterface.removeColumn('users', 'system_role');
    await queryInterface.removeColumn('users', 'university_email_verified_at');
    await queryInterface.removeColumn('users', 'university_email_verified');
    await queryInterface.removeColumn('users', 'university_email');
  },
};
