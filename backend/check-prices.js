const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false }
});

async function checkPrices() {
  try {
    const res = await pool.query(`
      SELECT id, category, listing_title, price_per_hour, price_per_day, pricing_type 
      FROM vendor_listings 
      ORDER BY created_at DESC 
      LIMIT 10;
    `);
    console.table(res.rows);
  } catch (err) {
    console.error(err);
  } finally {
    await pool.end();
  }
}

checkPrices();
