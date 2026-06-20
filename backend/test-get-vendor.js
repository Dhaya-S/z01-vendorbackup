const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false }
});

async function run() {
  const id = '18'; // Test vendor ID
  try {
    const vendorId = parseInt(id, 10);
    const [vendorResult, docsResult, bankResult, listingsResult, bookingsResult, reviewsResult, earningsResult] =
      await Promise.all([
        pool.query('SELECT * FROM vendors WHERE id = $1', [vendorId]),
        pool.query(
          'SELECT * FROM vendor_documents WHERE vendor_id = $1',
          [vendorId],
        ),
        pool.query(
          'SELECT * FROM vendor_bank_details WHERE vendor_id = $1',
          [vendorId],
        ),
        pool.query(
          `SELECT vl.*, 
            COUNT(b.id) AS booking_count
           FROM vendor_listings vl
           LEFT JOIN bookings b ON vl.id = b.listing_id
           WHERE vl.vendor_id = $1
           GROUP BY vl.id
           ORDER BY vl.created_at DESC`,
          [vendorId],
        ),
        pool.query(
          `SELECT b.*, u.name AS user_name, u.phone AS user_phone, u.email AS user_email,
                  vl.listing_title, vl.category
           FROM bookings b
           LEFT JOIN users u ON b.user_id = u.id
           LEFT JOIN vendor_listings vl ON b.listing_id = vl.id
           WHERE vl.vendor_id = $1
           ORDER BY b.created_at DESC`,
          [vendorId],
        ),
        pool.query(
          `SELECT r.*, vl.listing_title, u.name AS reviewer_name
           FROM reviews r
           LEFT JOIN vendor_listings vl ON r.listing_id = vl.id
           LEFT JOIN users u ON r.user_id = u.id::text
           WHERE vl.vendor_id = $1
           ORDER BY r.created_at DESC`,
          [vendorId],
        ),
        pool.query(
          `SELECT ve.*, b.id AS booking_ref
           FROM vendor_earnings ve
           LEFT JOIN bookings b ON ve.booking_id = b.id
           WHERE ve.vendor_id = $1
           ORDER BY ve.created_at DESC`,
          [vendorId],
        ),
      ]);

    console.log("vendorResult row count:", vendorResult.rows.length);
    if (vendorResult.rows.length > 0) {
      console.log("Vendor data:", vendorResult.rows[0]);
    } else {
      console.log("Vendor not found in database!");
    }
  } catch (err) {
    console.error("Error running query:", err);
  } finally {
    await pool.end();
  }
}

run();
