const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false },
});

async function main() {
  try {
    const limit = 20;
    const offset = 0;
    const { rows } = await pool.query(
      `
      SELECT r.id, r.listing_id, r.user_id, r.reason, r.description, r.created_at,
             vl.listing_title, v.company_name AS vendor_name
      FROM reports r
      LEFT JOIN vendor_listings vl ON r.listing_id = vl.id
      LEFT JOIN vendors v ON vl.vendor_id = v.id
      ORDER BY r.created_at DESC
      LIMIT $1 OFFSET $2
      `,
      [limit, offset]
    );
    console.log('Query result:');
    console.log(rows);
    process.exit(0);
  } catch (error) {
    console.error('Query failed:', error);
    process.exit(1);
  }
}

main();
