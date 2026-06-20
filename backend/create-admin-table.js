/**
 * Z01 Admin — Database Migration
 * Run: node create-admin-table.js
 *
 * Creates admin_users table and seeds default admin.
 * Also adds rejection_reason column to vendors if missing.
 *
 * Default credentials: admin@z01.com / Admin@123
 */

const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false },
});

async function migrate() {
  const client = await pool.connect();
  try {
    console.log('🚀 Running Z01 Admin migrations...\n');

    // 1. Create admin_users table
    await client.query(`
      CREATE TABLE IF NOT EXISTS admin_users (
        id         SERIAL PRIMARY KEY,
        email      VARCHAR UNIQUE NOT NULL,
        password_hash VARCHAR NOT NULL,
        name       VARCHAR,
        role       VARCHAR DEFAULT 'admin',
        created_at TIMESTAMP DEFAULT NOW()
      );
    `);
    console.log('✅ admin_users table created (or already exists)');

    // 2. Insert default admin (password: Admin@123)
    await client.query(`
      INSERT INTO admin_users (email, password_hash, name, role)
      VALUES (
        'admin@z01.com',
        '$2b$10$.mebvKmw1PSw683gxgJ86uHR/2PSbCY23co.xG3lklT5zVD7/csfm',
        'Z01 Admin',
        'admin'
      )
      ON CONFLICT (email) DO NOTHING;
    `);
    console.log('✅ Default admin seeded: admin@z01.com / Admin@123');

    // 3. Add rejection_reason column to vendors if it doesn't exist
    await client.query(`
      ALTER TABLE vendors 
      ADD COLUMN IF NOT EXISTS rejection_reason TEXT;
    `);
    console.log('✅ vendors.rejection_reason column added (or already exists)');

    console.log('\n🎉 All migrations completed successfully!');
    console.log('\nAdmin Login:');
    console.log('  Email:    admin@z01.com');
    console.log('  Password: Admin@123');
    console.log('\n⚠️  Change the password after first login!');
  } catch (error) {
    console.error('❌ Migration failed:', error.message);
    throw error;
  } finally {
    client.release();
    await pool.end();
  }
}

migrate().catch((err) => {
  console.error(err);
  process.exit(1);
});
