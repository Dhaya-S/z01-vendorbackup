const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false },
});

async function main() {
  try {
    // 1. Get list of all tables
    const { rows: tables } = await pool.query(`
      SELECT table_name 
      FROM information_schema.tables 
      WHERE table_schema = 'public'
    `);
    console.log('Tables in database:', tables.map(t => t.table_name));

    // 2. Check booking_issues table if exists
    if (tables.some(t => t.table_name === 'booking_issues')) {
      const { rows: issues } = await pool.query('SELECT * FROM booking_issues LIMIT 5');
      const { rows: count } = await pool.query('SELECT COUNT(*) FROM booking_issues');
      console.log(`\n=== booking_issues count: ${count[0].count} ===`);
      console.log(issues);
    } else {
      console.log('\n❌ booking_issues table does NOT exist!');
    }

    // 3. Check reports table if exists
    if (tables.some(t => t.table_name === 'reports')) {
      const { rows: reports } = await pool.query('SELECT * FROM reports LIMIT 5');
      const { rows: count } = await pool.query('SELECT COUNT(*) FROM reports');
      console.log(`\n=== reports count: ${count[0].count} ===`);
      console.log(reports);
    } else {
      console.log('\n❌ reports table does NOT exist!');
    }

    process.exit(0);
  } catch (error) {
    console.error('Query failed:', error);
    process.exit(1);
  }
}

main();
