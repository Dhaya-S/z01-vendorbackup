const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false },
});

async function main() {
  try {
    const booking_id = 1;
    const vendor_id = 18;
    const issue_description = "The package was damaged during delivery and some parts were missing.";
    const proof_urls = JSON.stringify(["https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=500"]);
    const status = "open";

    await pool.query('DELETE FROM booking_issues WHERE booking_id = $1', [booking_id]);
    const { rows } = await pool.query(
      `
      INSERT INTO booking_issues (booking_id, vendor_id, issue_description, proof_urls, status)
      VALUES ($1, $2, $3, $4, $5)
      RETURNING *
      `,
      [booking_id, vendor_id, issue_description, proof_urls, status]
    );
    console.log('Successfully inserted mock booking issue:');
    console.log(rows);
    process.exit(0);
  } catch (error) {
    console.error('Insertion failed:', error);
    process.exit(1);
  }
}

main();
