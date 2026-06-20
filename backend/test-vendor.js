const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false }
});

async function run() {
  try {
    console.log("--- VENDORS IN DB ---");
    const vendorsRes = await pool.query('SELECT id, company_name, email FROM vendors ORDER BY id;');
    console.table(vendorsRes.rows);

    console.log("\n--- DISTINCT VENDOR_IDS IN LISTINGS ---");
    const listingsRes = await pool.query('SELECT DISTINCT vendor_id FROM vendor_listings ORDER BY vendor_id;');
    console.table(listingsRes.rows);

  } catch (err) {
    console.error(err);
  } finally {
    await pool.end();
  }
}

run();
