import { Injectable, Inject, UnauthorizedException } from '@nestjs/common';
import { Pool } from 'pg';
import * as bcrypt from 'bcrypt';
import * as jwt from 'jsonwebtoken';

const mapOnboardingStatus = (onboardingStatus: string, verificationStatus: string) => {
  const status = (onboardingStatus || '').trim();
  const verify = (verificationStatus || '').trim();
  if (status === 'approved' || verify === 'Approved') return 'approved';
  if (status === 'rejected') return 'rejected';
  if (status === 'Completed') return 'submitted';
  return 'pending'; // 'Started', 'InProgress', etc.
};

@Injectable()
export class AdminService {
  constructor(@Inject('DATABASE_POOL') private pool: Pool) {}

  // ─────────────────────────────────────────────
  // AUTH
  // ─────────────────────────────────────────────
  async adminLogin(email: string, password: string) {
    const result = await this.pool.query(
      'SELECT * FROM admin_users WHERE email = $1',
      [email],
    );

    if (result.rows.length === 0) {
      throw new UnauthorizedException('Invalid credentials');
    }

    const admin = result.rows[0];
    const isValid = await bcrypt.compare(password, admin.password_hash);

    if (!isValid) {
      throw new UnauthorizedException('Invalid credentials');
    }

    const secret =
      process.env.ADMIN_JWT_SECRET || 'z01_admin_super_secret_2024';
    const token = jwt.sign(
      { id: admin.id, email: admin.email, name: admin.name, role: 'admin' },
      secret,
      { expiresIn: '7d' },
    );

    return {
      token,
      admin: { id: admin.id, name: admin.name, email: admin.email, role: admin.role },
    };
  }

  // ─────────────────────────────────────────────
  // DASHBOARD STATS
  // ─────────────────────────────────────────────
  async getDashboardStats() {
    const [
      vendorsResult,
      usersResult,
      bookingsResult,
      revenueResult,
      bookingsMonthResult,
      revenueMonthResult,
      recentVendorsResult,
      recentBookingsResult,
    ] = await Promise.all([
      this.pool.query(`
        SELECT 
          COUNT(*) AS total,
          COUNT(*) FILTER (WHERE onboarding_status IN ('Started', 'InProgress')) AS pending,
          COUNT(*) FILTER (WHERE onboarding_status = 'Completed' AND (verification_status IS NULL OR verification_status != 'Approved')) AS submitted,
          COUNT(*) FILTER (WHERE onboarding_status = 'approved' OR verification_status = 'Approved') AS approved,
          COUNT(*) FILTER (WHERE onboarding_status = 'rejected') AS rejected
        FROM vendors
      `),
      this.pool.query('SELECT COUNT(*) AS total FROM users'),
      this.pool.query('SELECT COUNT(*) AS total FROM bookings'),
      this.pool.query(
        "SELECT COALESCE(SUM(total_amount), 0) AS total FROM bookings WHERE status NOT IN ('cancelled', 'rejected')",
      ),
      this.pool.query(`
        SELECT COUNT(*) AS total FROM bookings 
        WHERE DATE_TRUNC('month', created_at) = DATE_TRUNC('month', NOW())
      `),
      this.pool.query(`
        SELECT COALESCE(SUM(total_amount), 0) AS total FROM bookings 
        WHERE DATE_TRUNC('month', created_at) = DATE_TRUNC('month', NOW())
        AND status NOT IN ('cancelled', 'rejected')
      `),
      this.pool.query(`
        SELECT id, company_name, contact_person, phone, email, service_types, created_at, onboarding_status, verification_status
        FROM vendors 
        WHERE onboarding_status = 'Completed' AND (verification_status IS NULL OR verification_status != 'Approved')
        ORDER BY created_at DESC 
        LIMIT 5
      `),
      this.pool.query(`
        SELECT b.id, b.status, b.total_amount, b.created_at,
               u.name AS user_name, vl.listing_title, v.company_name AS vendor_name
        FROM bookings b
        LEFT JOIN users u ON b.user_id = u.id
        LEFT JOIN vendor_listings vl ON b.listing_id = vl.id
        LEFT JOIN vendors v ON vl.vendor_id = v.id
        ORDER BY b.created_at DESC 
        LIMIT 5
      `),
    ]);

    const vendors = vendorsResult.rows[0];
    return {
      totalVendors: parseInt(vendors.total),
      pendingVendors: parseInt(vendors.pending),
      submittedVendors: parseInt(vendors.submitted),
      approvedVendors: parseInt(vendors.approved),
      rejectedVendors: parseInt(vendors.rejected),
      totalUsers: parseInt(usersResult.rows[0].total),
      totalBookings: parseInt(bookingsResult.rows[0].total),
      totalRevenue: parseFloat(revenueResult.rows[0].total),
      bookingsThisMonth: parseInt(bookingsMonthResult.rows[0].total),
      revenueThisMonth: parseFloat(revenueMonthResult.rows[0].total),
      recentVendors: recentVendorsResult.rows.map(row => ({
        ...row,
        onboarding_status: mapOnboardingStatus(row.onboarding_status, row.verification_status)
      })),
      recentBookings: recentBookingsResult.rows,
    };
  }

  // ─────────────────────────────────────────────
  // VENDORS
  // ─────────────────────────────────────────────
  async getAllVendors(
    status?: string,
    search?: string,
    page = 1,
    limit = 20,
  ) {
    const offset = (page - 1) * limit;
    const conditions: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    if (status && status !== 'all') {
      if (status === 'pending') {
        conditions.push(`v.onboarding_status IN ('Started', 'InProgress')`);
      } else if (status === 'submitted') {
        conditions.push(`v.onboarding_status = 'Completed' AND (v.verification_status IS NULL OR v.verification_status != 'Approved')`);
      } else if (status === 'approved') {
        conditions.push(`(v.onboarding_status = 'approved' OR v.verification_status = 'Approved')`);
      } else if (status === 'rejected') {
        conditions.push(`v.onboarding_status = 'rejected'`);
      } else {
        conditions.push(`v.onboarding_status = $${paramIndex++}`);
        params.push(status);
      }
    }

    if (search) {
      conditions.push(
        `(v.company_name ILIKE $${paramIndex} OR v.contact_person ILIKE $${paramIndex} OR v.email ILIKE $${paramIndex} OR v.phone ILIKE $${paramIndex})`,
      );
      params.push(`%${search}%`);
      paramIndex++;
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const [dataResult, countResult] = await Promise.all([
      this.pool.query(
        `
        SELECT v.id, v.user_id, v.company_name, v.contact_person, v.phone, v.email,
               v.business_type, v.gst_number, v.service_types, v.bio,
               v.profile_photo, v.cover_photo, v.location, v.onboarding_status, v.verification_status,
               v.current_step, v.rejection_reason, v.created_at,
               vd.id AS doc_id
        FROM vendors v
        LEFT JOIN vendor_documents vd ON v.id = vd.vendor_id
        ${whereClause}
        ORDER BY v.created_at DESC
        LIMIT $${paramIndex} OFFSET $${paramIndex + 1}
      `,
        [...params, limit, offset],
      ),
      this.pool.query(
        `SELECT COUNT(*) FROM vendors v ${whereClause}`,
        params,
      ),
    ]);

    const mappedData = dataResult.rows.map(row => ({
      ...row,
      onboarding_status: mapOnboardingStatus(row.onboarding_status, row.verification_status)
    }));

    return {
      data: mappedData,
      total: parseInt(countResult.rows[0].count),
      page,
      limit,
      totalPages: Math.ceil(parseInt(countResult.rows[0].count) / limit),
    };
  }

  async getVendorById(id: string) {
    const vendorId = parseInt(id, 10);
    const [vendorResult, docsResult, bankResult, listingsResult, bookingsResult, reviewsResult, earningsResult] =
      await Promise.all([
        this.pool.query('SELECT * FROM vendors WHERE id = $1', [vendorId]),
        this.pool.query(
          'SELECT * FROM vendor_documents WHERE vendor_id = $1',
          [vendorId],
        ),
        this.pool.query(
          'SELECT * FROM vendor_bank_details WHERE vendor_id = $1',
          [vendorId],
        ),
        this.pool.query(
          `SELECT vl.*, 
            COUNT(b.id) AS booking_count
           FROM vendor_listings vl
           LEFT JOIN bookings b ON vl.id = b.listing_id
           WHERE vl.vendor_id = $1
           GROUP BY vl.id
           ORDER BY vl.created_at DESC`,
          [vendorId],
        ),
        this.pool.query(
          `SELECT b.*, u.name AS user_name, u.phone AS user_phone, u.email AS user_email,
                  vl.listing_title, vl.category
           FROM bookings b
           LEFT JOIN users u ON b.user_id = u.id
           LEFT JOIN vendor_listings vl ON b.listing_id = vl.id
           WHERE vl.vendor_id = $1
           ORDER BY b.created_at DESC`,
          [vendorId],
        ),
        this.pool.query(
          `SELECT r.*, vl.listing_title, u.name AS reviewer_name
           FROM reviews r
           LEFT JOIN vendor_listings vl ON r.listing_id = vl.id
           LEFT JOIN users u ON r.user_id = u.id::text
           WHERE vl.vendor_id = $1
           ORDER BY r.created_at DESC`,
          [vendorId],
        ),
        this.pool.query(
          `SELECT ve.*, b.id AS booking_ref
           FROM vendor_earnings ve
           LEFT JOIN bookings b ON ve.booking_id = b.id
           WHERE ve.vendor_id = $1
           ORDER BY ve.created_at DESC`,
          [vendorId],
        ),
      ]);

    if (vendorResult.rows.length === 0) return null;

    const vendor = vendorResult.rows[0];
    const earnings = earningsResult.rows;
    const totalRevenue = earnings
      .filter((e) => e.status === 'paid')
      .reduce((sum, e) => sum + parseFloat(e.amount || 0), 0);
    const totalPending = earnings
      .filter((e) => e.status === 'pending')
      .reduce((sum, e) => sum + parseFloat(e.amount || 0), 0);
    const avgRating =
      reviewsResult.rows.length > 0
        ? reviewsResult.rows.reduce((s, r) => s + parseFloat(r.rating || 0), 0) /
          reviewsResult.rows.length
        : 0;

    return {
      ...vendor,
      onboarding_status: mapOnboardingStatus(vendor.onboarding_status, vendor.verification_status),
      documents: docsResult.rows[0] || null,
      bankDetails: bankResult.rows[0] || null,
      listings: listingsResult.rows,
      bookings: bookingsResult.rows,
      reviews: reviewsResult.rows,
      earnings: earningsResult.rows,
      stats: {
        totalListings: listingsResult.rows.length,
        totalBookings: bookingsResult.rows.length,
        totalRevenue,
        totalPending,
        avgRating: Math.round(avgRating * 10) / 10,
      },
    };
  }

  async approveVendor(id: string) {
    const vendorId = parseInt(id, 10);
    const result = await this.pool.query(
      `UPDATE vendors SET onboarding_status = 'Completed', verification_status = 'Approved', rejection_reason = NULL 
       WHERE id = $1 RETURNING id, company_name, onboarding_status`,
      [vendorId],
    );
    return result.rows[0];
  }

  async rejectVendor(id: string, reason: string) {
    const vendorId = parseInt(id, 10);
    const result = await this.pool.query(
      `UPDATE vendors SET onboarding_status = 'rejected', verification_status = 'Rejected', rejection_reason = $2 
       WHERE id = $1 RETURNING id, company_name, onboarding_status, rejection_reason`,
      [vendorId, reason],
    );
    return result.rows[0];
  }

  // ─────────────────────────────────────────────
  // LISTINGS
  // ─────────────────────────────────────────────
  async getAllListings(
    category?: string,
    vendorId?: string,
    search?: string,
    status?: string,
    page = 1,
    limit = 20,
  ) {
    const offset = (page - 1) * limit;
    const conditions: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    if (category && category !== 'all') {
      conditions.push(`vl.category = $${paramIndex++}`);
      params.push(category);
    }
    if (vendorId) {
      conditions.push(`vl.vendor_id = $${paramIndex++}`);
      params.push(parseInt(vendorId, 10));
    }
    if (status && status !== 'all') {
      conditions.push(`vl.status = $${paramIndex++}`);
      params.push(status);
    }
    if (search) {
      conditions.push(`vl.listing_title ILIKE $${paramIndex++}`);
      params.push(`%${search}%`);
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const [dataResult, countResult] = await Promise.all([
      this.pool.query(
        `
        SELECT vl.*, 
               CASE WHEN COALESCE(vl.price_per_day, 0) > 0 THEN vl.price_per_day ELSE COALESCE(vl.price_per_hour, 0) END AS price,
               v.company_name AS vendor_name, v.contact_person
        FROM vendor_listings vl
        LEFT JOIN vendors v ON vl.vendor_id = v.id
        ${whereClause}
        ORDER BY vl.created_at DESC
        LIMIT $${paramIndex} OFFSET $${paramIndex + 1}
      `,
        [...params, limit, offset],
      ),
      this.pool.query(
        `SELECT COUNT(*) FROM vendor_listings vl ${whereClause}`,
        params,
      ),
    ]);

    return {
      data: dataResult.rows,
      total: parseInt(countResult.rows[0].count),
      page,
      limit,
      totalPages: Math.ceil(parseInt(countResult.rows[0].count) / limit),
    };
  }

  // ─────────────────────────────────────────────
  // BOOKINGS
  // ─────────────────────────────────────────────
  async getAllBookings(
    status?: string,
    from?: string,
    to?: string,
    search?: string,
    page = 1,
    limit = 20,
  ) {
    const offset = (page - 1) * limit;
    const conditions: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    if (status && status !== 'all') {
      conditions.push(`b.status = $${paramIndex++}`);
      params.push(status);
    }
    if (from) {
      conditions.push(`b.start_date >= $${paramIndex++}`);
      params.push(from);
    }
    if (to) {
      conditions.push(`b.end_date <= $${paramIndex++}`);
      params.push(to);
    }
    if (search) {
      conditions.push(
        `(u.name ILIKE $${paramIndex} OR v.company_name ILIKE $${paramIndex} OR vl.listing_title ILIKE $${paramIndex})`,
      );
      params.push(`%${search}%`);
      paramIndex++;
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const [dataResult, countResult] = await Promise.all([
      this.pool.query(
        `
        SELECT b.*, 
               u.name AS user_name, u.phone AS user_phone, u.email AS user_email,
               v.company_name AS vendor_name, v.contact_person AS vendor_contact, v.phone AS vendor_phone,
               vl.listing_title, vl.category, vl.image_1 AS listing_image
        FROM bookings b
        LEFT JOIN users u ON b.user_id = u.id
        LEFT JOIN vendor_listings vl ON b.listing_id = vl.id
        LEFT JOIN vendors v ON vl.vendor_id = v.id
        ${whereClause}
        ORDER BY b.created_at DESC
        LIMIT $${paramIndex} OFFSET $${paramIndex + 1}
      `,
        [...params, limit, offset],
      ),
      this.pool.query(
        `SELECT COUNT(*), SUM(total_amount) AS total_revenue FROM bookings b 
         LEFT JOIN users u ON b.user_id = u.id
         LEFT JOIN vendor_listings vl ON b.listing_id = vl.id
         LEFT JOIN vendors v ON vl.vendor_id = v.id
         ${whereClause}`,
        params,
      ),
    ]);

    return {
      data: dataResult.rows,
      total: parseInt(countResult.rows[0].count),
      totalRevenue: parseFloat(countResult.rows[0].total_revenue || 0),
      page,
      limit,
      totalPages: Math.ceil(parseInt(countResult.rows[0].count) / limit),
    };
  }

  // ─────────────────────────────────────────────
  // USERS
  // ─────────────────────────────────────────────
  async getAllUsers(search?: string, page = 1, limit = 20) {
    const offset = (page - 1) * limit;
    const conditions: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    if (search) {
      conditions.push(
        `(u.name ILIKE $${paramIndex} OR u.email ILIKE $${paramIndex} OR u.phone ILIKE $${paramIndex})`,
      );
      params.push(`%${search}%`);
      paramIndex++;
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const [dataResult, countResult] = await Promise.all([
      this.pool.query(
        `
        SELECT u.*, COUNT(b.id) AS total_bookings
        FROM users u
        LEFT JOIN bookings b ON u.id = b.user_id
        ${whereClause}
        GROUP BY u.id
        ORDER BY u.created_at DESC
        LIMIT $${paramIndex} OFFSET $${paramIndex + 1}
      `,
        [...params, limit, offset],
      ),
      this.pool.query(
        `SELECT COUNT(*) FROM users u ${whereClause}`,
        params,
      ),
    ]);

    return {
      data: dataResult.rows,
      total: parseInt(countResult.rows[0].count),
      page,
      limit,
      totalPages: Math.ceil(parseInt(countResult.rows[0].count) / limit),
    };
  }

  // ─────────────────────────────────────────────
  // REVIEWS
  // ─────────────────────────────────────────────
  async getAllReviews(rating?: number, page = 1, limit = 20) {
    const offset = (page - 1) * limit;
    const conditions: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    if (rating) {
      conditions.push(`r.rating = $${paramIndex++}`);
      params.push(rating);
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const [dataResult, countResult, avgResult] = await Promise.all([
      this.pool.query(
        `
        SELECT r.*, vl.listing_title, v.company_name AS vendor_name,
               u.name AS reviewer_name
        FROM reviews r
        LEFT JOIN vendor_listings vl ON r.listing_id = vl.id
        LEFT JOIN vendors v ON vl.vendor_id = v.id
        LEFT JOIN users u ON r.user_id = u.id::text
        ${whereClause}
        ORDER BY r.created_at DESC
        LIMIT $${paramIndex} OFFSET $${paramIndex + 1}
      `,
        [...params, limit, offset],
      ),
      this.pool.query(
        `SELECT COUNT(*) FROM reviews r ${whereClause}`,
        params,
      ),
      this.pool.query('SELECT AVG(rating) AS avg_rating FROM reviews'),
    ]);

    return {
      data: dataResult.rows,
      total: parseInt(countResult.rows[0].count),
      avgRating: parseFloat(avgResult.rows[0].avg_rating || 0).toFixed(1),
      page,
      limit,
      totalPages: Math.ceil(parseInt(countResult.rows[0].count) / limit),
    };
  }

  // ─────────────────────────────────────────────
  // ISSUES
  // ─────────────────────────────────────────────
  async getAllIssues(status?: string, page = 1, limit = 20) {
    const offset = (page - 1) * limit;
    const conditions: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    if (status && status !== 'all') {
      conditions.push(`i.status = $${paramIndex++}`);
      params.push(status);
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const [dataResult, countResult] = await Promise.all([
      this.pool.query(
        `
        SELECT i.id, i.booking_id, i.vendor_id, i.status, i.created_at,
               i.issue_description AS description, i.proof_urls AS urls,
               v.company_name AS vendor_name, b.id AS booking_ref,
               b.total_amount AS booking_amount
        FROM booking_issues i
        LEFT JOIN vendors v ON i.vendor_id = v.id
        LEFT JOIN bookings b ON i.booking_id = b.id
        ${whereClause}
        ORDER BY i.created_at DESC
        LIMIT $${paramIndex} OFFSET $${paramIndex + 1}
      `,
        [...params, limit, offset],
      ),
      this.pool.query(
        `SELECT COUNT(*) FROM booking_issues i ${whereClause}`,
        params,
      ),
    ]);

    return {
      data: dataResult.rows,
      total: parseInt(countResult.rows[0].count),
      page,
      limit,
      totalPages: Math.ceil(parseInt(countResult.rows[0].count) / limit),
    };
  }

  async getAllListingReports(page = 1, limit = 20) {
    const offset = (page - 1) * limit;
    const [dataResult, countResult] = await Promise.all([
      this.pool.query(
        `
        SELECT r.id, r.listing_id, r.user_id, r.reason, r.description, r.created_at,
               vl.listing_title, v.company_name AS vendor_name
        FROM reports r
        LEFT JOIN vendor_listings vl ON r.listing_id = vl.id
        LEFT JOIN vendors v ON vl.vendor_id = v.id
        ORDER BY r.created_at DESC
        LIMIT $1 OFFSET $2
        `,
        [limit, offset],
      ),
      this.pool.query('SELECT COUNT(*) FROM reports'),
    ]);

    return {
      data: dataResult.rows,
      total: parseInt(countResult.rows[0].count),
      page,
      limit,
      totalPages: Math.ceil(parseInt(countResult.rows[0].count) / limit),
    };
  }

  // ─────────────────────────────────────────────
  // ANALYTICS
  // ─────────────────────────────────────────────
  async getRevenueAnalytics() {
    const result = await this.pool.query(`
      SELECT 
        TO_CHAR(DATE_TRUNC('month', created_at), 'Mon YYYY') AS month,
        DATE_TRUNC('month', created_at) AS month_date,
        SUM(total_amount) AS revenue,
        COUNT(*) AS bookings
      FROM bookings
      WHERE created_at >= NOW() - INTERVAL '12 months'
        AND status NOT IN ('cancelled', 'rejected')
      GROUP BY DATE_TRUNC('month', created_at)
      ORDER BY month_date ASC
    `);

    const totalRevenue = result.rows.reduce(
      (sum, r) => sum + parseFloat(r.revenue || 0),
      0,
    );
    const avgMonthly =
      result.rows.length > 0 ? totalRevenue / result.rows.length : 0;

    return {
      monthly: result.rows,
      totalRevenue,
      avgMonthlyRevenue: Math.round(avgMonthly),
    };
  }

  async getBookingAnalytics() {
    const [dailyResult, categoryResult, statusResult] = await Promise.all([
      this.pool.query(`
        SELECT 
          TO_CHAR(DATE_TRUNC('day', created_at), 'DD Mon') AS day,
          DATE_TRUNC('day', created_at) AS day_date,
          COUNT(*) AS bookings
        FROM bookings
        WHERE created_at >= NOW() - INTERVAL '30 days'
        GROUP BY DATE_TRUNC('day', created_at)
        ORDER BY day_date ASC
      `),
      this.pool.query(`
        SELECT vl.category, COUNT(b.id) AS bookings, 
               COALESCE(SUM(b.total_amount), 0) AS revenue
        FROM bookings b
        LEFT JOIN vendor_listings vl ON b.listing_id = vl.id
        WHERE b.status NOT IN ('cancelled', 'rejected')
        GROUP BY vl.category
      `),
      this.pool.query(`
        SELECT status, COUNT(*) AS count
        FROM bookings
        GROUP BY status
      `),
    ]);

    return {
      daily: dailyResult.rows,
      byCategory: categoryResult.rows,
      byStatus: statusResult.rows,
    };
  }

  async getTopVendors() {
    const result = await this.pool.query(`
      SELECT v.id, v.company_name, v.contact_person, v.service_types,
             COUNT(b.id) AS total_bookings,
             COALESCE(SUM(b.total_amount), 0) AS total_revenue,
             COALESCE(AVG(r.rating), 0) AS avg_rating
      FROM vendors v
      LEFT JOIN vendor_listings vl ON v.id = vl.vendor_id
      LEFT JOIN bookings b ON vl.id = b.listing_id AND b.status NOT IN ('cancelled', 'rejected')
      LEFT JOIN reviews r ON vl.id = r.listing_id
      WHERE v.onboarding_status = 'approved' OR v.verification_status = 'Approved'
      GROUP BY v.id
      ORDER BY total_revenue DESC
      LIMIT 10
    `);

    return result.rows;
  }

  async getGrowthAnalytics() {
    const [usersResult, vendorsResult] = await Promise.all([
      this.pool.query(`
        SELECT 
          TO_CHAR(DATE_TRUNC('month', created_at), 'Mon YYYY') AS month,
          DATE_TRUNC('month', created_at) AS month_date,
          COUNT(*) AS new_users
        FROM users
        WHERE created_at >= NOW() - INTERVAL '12 months'
        GROUP BY DATE_TRUNC('month', created_at)
        ORDER BY month_date ASC
      `),
      this.pool.query(`
        SELECT 
          TO_CHAR(DATE_TRUNC('month', created_at), 'Mon YYYY') AS month,
          DATE_TRUNC('month', created_at) AS month_date,
          COUNT(*) AS new_vendors
        FROM vendors
        WHERE created_at >= NOW() - INTERVAL '12 months'
        GROUP BY DATE_TRUNC('month', created_at)
        ORDER BY month_date ASC
      `),
    ]);

    return {
      userGrowth: usersResult.rows,
      vendorGrowth: vendorsResult.rows,
    };
  }
}
