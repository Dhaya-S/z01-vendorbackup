import 'api_client.dart';

/// Mirrors vendorService.js — all vendor-related API calls.
/// Connects to NestJS backend → Neon PostgreSQL / Cloudflare R2.
class VendorService {
  static final VendorService _instance = VendorService._internal();
  factory VendorService() => _instance;
  VendorService._internal();

  final _dio = ApiClient().dio;

  // ── Vendor Profile ────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getCurrentVendor() async {
    final r = await _dio.get('/vendors/me');
    return r.data as Map<String, dynamic>;
  }

  // ── Unified Dashboard Load (single request) ───────────────────────────────
  /// Returns { vendor, listings, bookings } in one HTTP round-trip.
  Future<Map<String, dynamic>> getDashboardData() async {
    final r = await _dio.get('/vendors/dashboard');
    return r.data as Map<String, dynamic>;
  }

  // ── Business / Profile Details ────────────────────────────────────────────
  /// Used by:
  ///   Step 1 → { serviceTypes: [...] }
  ///   Step 2 → { contactPerson, companyName, email, phone, bio, profilePhoto }
  ///   Step 3 → { location: { address, displayName } }
  ///   Step 4 → { documents: { government_id, selfie, business_registration } }
  Future<Map<String, dynamic>> saveBusinessDetails(
      Map<String, dynamic> details) async {
    final r = await _dio.post('/vendors/details', data: details);
    return r.data as Map<String, dynamic>;
  }

  // ── Documents ─────────────────────────────────────────────────────────────
  /// Used by Step 4 → { government_id, selfie, business_registration }
  Future<Map<String, dynamic>> saveDocuments(
      Map<String, dynamic> documents) async {
    final r = await _dio.post('/vendors/documents', data: documents);
    return r.data as Map<String, dynamic>;
  }

  // ── Bank Details ──────────────────────────────────────────────────────────
  /// Used by Step 5 → { holderName, bankName, accountNumber, ifscCode, upiId }
  Future<Map<String, dynamic>> saveBankDetails(
      Map<String, dynamic> details) async {
    final r = await _dio.post('/vendors/bank-details', data: details);
    return r.data as Map<String, dynamic>;
  }

  // ── Onboarding Status ─────────────────────────────────────────────────────
  /// Advances the step counter on the backend and optionally sets status.
  Future<void> updateOnboardingStatus(int currentStep,
      {String status = 'InProgress'}) async {
    await _dio.put('/vendors/status',
        data: {'currentStep': currentStep, 'status': status});
  }

  // ── Listings ──────────────────────────────────────────────────────────────
  /// Fetches listings across all 3 categories (Studios, Equipment, Manpower)
  /// and returns them as a single merged list.
  Future<List<dynamic>> getAllProducts() async {
    final results = await Future.wait([
      _dio.get('/studios/my-listings').then((r) => (r.data as List<dynamic>).map((e) => {...(e as Map<String, dynamic>), 'category': 'Studio'}).toList()).catchError((_) => <Map<String, dynamic>>[]),
      _dio.get('/equipment/my-listings').then((r) => (r.data as List<dynamic>).map((e) => {...(e as Map<String, dynamic>), 'category': 'Equipment'}).toList()).catchError((_) => <Map<String, dynamic>>[]),
      _dio.get('/manpower/my-listings').then((r) => (r.data as List<dynamic>).map((e) => {...(e as Map<String, dynamic>), 'category': 'Manpower'}).toList()).catchError((_) => <Map<String, dynamic>>[]),
    ]);
    return results.expand((list) => list).toList();
  }

  Future<Map<String, dynamic>> listProduct(
      Map<String, dynamic> productData) async {
    final category = (productData['category'] as String? ?? '').toLowerCase();
    final endpoint = category == 'equipment'
        ? '/equipment'
        : category == 'manpower'
            ? '/manpower'
            : '/studios';
    final r = await _dio.post(endpoint, data: productData);
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProduct(
      String id, String category, Map<String, dynamic> productData) async {
    final catLower = category.toLowerCase();
    final endpoint = catLower == 'equipment'
        ? '/equipment/$id'
        : catLower == 'manpower'
            ? '/manpower/$id'
            : '/studios/$id';
    final r = await _dio.put(endpoint, data: productData);
    return r.data as Map<String, dynamic>;
  }

  Future<void> deleteProduct(String id, String category) async {
    final catLower = category.toLowerCase();
    final endpoint = catLower == 'equipment'
        ? '/equipment/$id'
        : catLower == 'manpower'
            ? '/manpower/$id'
            : '/studios/$id';
    await _dio.delete(endpoint);
  }

  // ── Bookings ──────────────────────────────────────────────────────────────
  Future<List<dynamic>> getBookings(String userId) async {
    final r = await _dio.get('/bookings/$userId');
    return r.data['data'] as List<dynamic>;
  }

  Future<List<dynamic>> getVendorBookings(String vendorId) async {
    final r = await _dio.get('/bookings/vendor/$vendorId');
    return r.data['data'] as List<dynamic>;
  }

  /// Updates the status of a booking (e.g. 'cancelled', 'completed', 'confirmed').
  /// Calls PATCH /bookings/:id/status
  Future<void> updateBookingStatus(String bookingId, String status) async {
    await _dio.patch('/bookings/$bookingId/status', data: {'status': status});
  }

  Future<void> markAsDelivered(String bookingId, List<String> urls) async {
    await _dio.post('/bookings/$bookingId/deliver', data: {'urls': urls});
  }

  Future<void> reportDeliveryIssue(String bookingId, String vendorId, String description, List<String> urls) async {
    await _dio.post('/bookings/$bookingId/issues', data: {
      'vendor_id': int.parse(vendorId),
      'description': description,
      'urls': urls,
    });
  }

  // ── Notifications ──────────────────────────────────────────────────────────
  Future<List<dynamic>> getNotifications(String vendorId) async {
    final response = await _dio.get('/vendors/$vendorId/notifications');
    return response.data as List<dynamic>;
  }

  // ── Payout History ─────────────────────────────────────────────────────────
  Future<List<dynamic>> getPayoutHistory(String vendorId) async {
    final response = await _dio.get('/vendors/$vendorId/payouts');
    return response.data as List<dynamic>;
  }

  // ── Review Replies ────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> replyToReview(String reviewId, String reply) async {
    final r = await _dio.post('/vendors/reviews/$reviewId/reply', data: {'reply': reply});
    return r.data as Map<String, dynamic>;
  }
}
