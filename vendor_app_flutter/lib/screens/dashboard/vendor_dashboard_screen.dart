import 'dart:async';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import 'business_profile_screen.dart';
import 'support_help_screen.dart';
import 'account_settings_screen.dart';
import 'verification_screen.dart';
import 'notification_settings_screen.dart';
import 'reviews_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth_service.dart';
import '../../core/vendor_service.dart';
import '../../core/constants.dart';
import '../../models/vendor_model.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/booking_row.dart';
import 'listings_screen.dart';
import 'bookings_tab.dart';
import 'earnings_tab.dart';
import 'view_listing_screen.dart';

/// VendorDashboardScreen
class VendorDashboardScreen extends StatefulWidget {
  final int initialIndex;
  final bool openReviews;
  const VendorDashboardScreen({super.key, this.initialIndex = 0, this.openReviews = false});
  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  VendorModel? _vendor;
  List<Map<String, dynamic>> _listings = [];
  List<Map<String, dynamic>> _bookings = [];
  List<Map<String, dynamic>> _reviews = [];
  int _unreadNotifications = 0;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isRefreshing = false; // silent background refresh
  int _listingsRefreshKey = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);
    _loadData().then((_) {
      if (widget.openReviews && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ReviewsScreen(vendor: _vendor?.toJson(), reviews: _reviews)),
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Called by the OS when app returns from background — catches bookings
  /// cancelled by the user app while vendor app was backgrounded.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _silentRefresh();
    }
  }

  /// Silently re-fetches data without showing the full loading screen.
  Future<void> _silentRefresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      final data = await VendorService().getDashboardData();
      final vendorData   = data['vendor']   as Map<String, dynamic>? ?? {};
      final listData     = data['listings'] as List<dynamic>? ?? [];
      final bookingsData = data['bookings'] as List<dynamic>? ?? [];
      final reviewsData  = data['reviews'] as List<dynamic>? ?? [];
      final unreadCount  = data['unread_notifications_count'] as int? ?? 0;
      if (mounted) {
        setState(() {
          if (vendorData.isNotEmpty) _vendor = VendorModel.fromJson(vendorData);
          _listings = listData.cast<Map<String, dynamic>>();
          _bookings = bookingsData.cast<Map<String, dynamic>>();
          _reviews = reviewsData.cast<Map<String, dynamic>>();
          _unreadNotifications = unreadCount;
          _listingsRefreshKey++;
        });
      }
    } catch (e) {
      debugPrint('Silent refresh error: $e');
    } finally {
      _isRefreshing = false;
    }
  }

  String? _errorMessage;

  Future<void> _loadData() async {
    if (mounted) setState(() { _hasError = false; _errorMessage = null; });
    try {
      final user = await AuthService().getCurrentUser();
      if (user == null && mounted) { context.go('/'); return; }

      // Single unified request — replaces 5 separate API calls
      final data = await VendorService().getDashboardData();

      final vendorData = data['vendor'] as Map<String, dynamic>? ?? {};
      final listData   = data['listings'] as List<dynamic>? ?? [];
      final bookingsData = data['bookings'] as List<dynamic>? ?? [];
      final reviewsData  = data['reviews'] as List<dynamic>? ?? [];
      final unreadCount  = data['unread_notifications_count'] as int? ?? 0;

      if (mounted) {
        setState(() {
          if (vendorData.isNotEmpty) _vendor = VendorModel.fromJson(vendorData);
          _listings = listData.cast<Map<String, dynamic>>();
          _bookings = bookingsData.cast<Map<String, dynamic>>();
          _reviews = reviewsData.cast<Map<String, dynamic>>();
          _unreadNotifications = unreadCount;
          _listingsRefreshKey++;
          _hasError = false;
        });
      }
    } on DioException catch (e) {
      debugPrint('Dashboard load DioError: ${e.message}');
      if (mounted) {
        setState(() {
          _hasError = true;
          if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
            _errorMessage = 'The server is taking too long to respond. It might be waking up from sleep. Please try again.';
          } else if (e.type == DioExceptionType.connectionError) {
            _errorMessage = 'Could not connect to the server. Please check your internet connection.';
          } else {
            _errorMessage = 'Server error: ${e.response?.statusCode ?? "Unknown"}. Please try again later.';
          }
        });
      }
    } catch (e) {
      debugPrint('Dashboard load error: $e');
      if (mounted) setState(() {
        _hasError = true;
        _errorMessage = 'An unexpected error occurred. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogout() async {
    await AuthService().logout();
    if (!mounted) return;
    context.go('/');
  }

  void _goToListings() => setState(() => _currentIndex = 1);

  /// Called when user taps a bottom-nav tab.
  /// Silently refreshes data when returning to Dashboard (0) or Bookings (2).
  void _onTabTap(int index) {
    setState(() => _currentIndex = index);
    if (index == 0 || index == 2) {
      _silentRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: kBgColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: kPrimaryColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.star_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 28),
              const CircularProgressIndicator(color: kPrimaryColor, strokeWidth: 2.5),
              const SizedBox(height: 20),
              const Text(
                'Syncing your marketplace...',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kTextSecondary),
              ),
            ],
          ),
        ),
      );
    }

    // Show error/retry screen when data failed to load
    if (_hasError) {
      return Scaffold(
        backgroundColor: kBgColor,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.wifi_off_rounded, color: Color(0xFFDC2626), size: 36),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Could not load dashboard',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kTextPrimary),
                ),
                const SizedBox(height: 8),
                Text(
                  _errorMessage ?? 'Check your internet connection and try again.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: kTextSecondary, height: 1.5),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: 180,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _isLoading = true);
                      _loadData();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final hasListings = _listings.isNotEmpty;
    final onCreateListing = () async {
      final res = await context.push('/create-listing');
      if (res == true) _loadData();
    };
    final onCreateEquipment = () async {
      final res = await context.push('/create-equipment');
      if (res == true) _loadData();
    };
    final onCreateManpower = () async {
      final res = await context.push('/create-service');
      if (res == true) _loadData();
    };
    final onEditListing = (Map<String, dynamic> listing) async {
      final cat = (listing['category'] ?? '').toString().toLowerCase();
      String route;
      if (cat == 'equipment') {
        route = '/create-equipment';
      } else if (cat == 'manpower' || cat == 'service') {
        route = '/create-service';
      } else {
        route = '/create-listing';
      }
      final res = await context.push(route, extra: listing);
      if (res == true) _loadData();
    };

    final List<Widget> screens = [
      hasListings
          ? _ActiveDashboard(
              vendor: _vendor, 
              listings: _listings, 
              bookings: _bookings, 
              reviews: _reviews,
              unreadCount: _unreadNotifications,
              onNavigate: (i) => setState(() => _currentIndex = i), 
              onCreateListing: onCreateListing,
              onCreateEquipment: onCreateEquipment,
              onCreateManpower: onCreateManpower,
              onEditListing: onEditListing,
            )
          : _EmptyDashboard(
              vendor: _vendor,
              unreadCount: _unreadNotifications,
              onCreateListing: onCreateListing,
              onCreateEquipment: onCreateEquipment,
              onCreateManpower: onCreateManpower,
              onNavigate: (i) => setState(() => _currentIndex = i),
            ),
      ListingsScreen(key: ValueKey(_listingsRefreshKey), vendor: _vendor, onRefresh: _loadData),
      BookingsTab(bookings: _bookings, onRefresh: _silentRefresh),
      EarningsTab(bookings: _bookings, vendor: _vendor, onRefresh: _silentRefresh),
      _ProfileTab(
        vendor: _vendor,
        listings: _listings,
        bookings: _bookings,
        reviews: _reviews,
        onLogout: _handleLogout,
        onNavigate: (i) => setState(() => _currentIndex = i),
      ),
    ];
    return Scaffold(
      backgroundColor: kBgColor,
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: _BottomNav(currentIndex: _currentIndex, onTap: _onTabTap),
    );
  }
}

// ------------------------------ Bottom Navigation Bar ------------------------------
class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final void Function(int) onTap;
  const _BottomNav({required this.currentIndex, required this.onTap});
  static const _items = [
    (Icons.grid_view_rounded, Icons.grid_view_rounded, 'Dashboard'),
    (Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'Listings'),
    (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Bookings'),
    (Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded, 'Earnings'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, -4))], border: const Border(top: BorderSide(color: Color(0xFFEEEEEE), width: 0.5))),
      child: SafeArea(top: false, child: SizedBox(height: 64, child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: List.generate(_items.length, (i) {
        final item = _items[i];
        final isSelected = i == currentIndex;
        return Expanded(child: GestureDetector(onTap: () => onTap(i), behavior: HitTestBehavior.opaque, child: AnimatedContainer(duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(vertical: 8), child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5), decoration: BoxDecoration(color: isSelected ? kPrimaryLight : Colors.transparent, borderRadius: BorderRadius.circular(20)), child: Icon(isSelected ? item.$2 : item.$1, size: 22, color: isSelected ? kPrimaryColor : const Color(0xFFADB5BD))),
          const SizedBox(height: 2),
          AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 200), style: TextStyle(fontSize: 9.5, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: isSelected ? kPrimaryColor : const Color(0xFFADB5BD), letterSpacing: 0.2), child: Text(item.$3)),
        ]))));
      })))),
    );
  }
}

// ── Name helpers ──────────────────────────────────────────────────────────────────
String _vendorFirstName(VendorModel? v) {
  if (v == null) return 'Vendor';
  final cp = v.contactPerson?.trim();
  if (cp != null && cp.isNotEmpty) return cp.split(' ').first;
  final cn = v.companyName?.trim();
  if (cn != null && cn.isNotEmpty) return cn.split(' ').first;
  return 'Vendor';
}
String _vendorInitial(VendorModel? v) => _vendorFirstName(v)[0].toUpperCase();

bool _hasDashboardService(VendorModel? vendor, String type) {
  if (vendor == null || vendor.serviceTypes == null || vendor.serviceTypes!.isEmpty) {
    return true; // default
  }
  final types = vendor.serviceTypes!.map((e) => e.toLowerCase()).toList();
  if (type.toLowerCase() == 'manpower' || type.toLowerCase() == 'service') {
    return types.contains('manpower') || types.contains('service');
  }
  return types.contains(type.toLowerCase());
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// STATE 1 – Empty Dashboard (no listings yet)
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class _EmptyDashboard extends StatelessWidget {
  final VendorModel? vendor;
  final int unreadCount;
  final VoidCallback onCreateListing;
  final VoidCallback onCreateEquipment;
  final VoidCallback onCreateManpower;
  final void Function(int) onNavigate;

  const _EmptyDashboard({
    this.vendor,
    this.unreadCount = 0,
    required this.onCreateListing,
    required this.onCreateEquipment,
    required this.onCreateManpower,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // App Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: kPrimaryColor,
                    radius: 20,
                    backgroundImage: vendor?.profilePhoto != null && vendor!.profilePhoto!.isNotEmpty
                        ? NetworkImage(vendor!.profilePhoto!)
                        : null,
                    child: vendor?.profilePhoto != null && vendor!.profilePhoto!.isNotEmpty
                        ? null
                        : Text(
                            _vendorInitial(vendor),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Welcome, ${_vendorFirstName(vendor)}',
                             style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kTextPrimary)),
                        const Text("Let's get your marketplace ready", 
                             style: TextStyle(fontSize: 12, color: kTextSecondary)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.push('/notifications'),
                    child: Stack(
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: Color(0xFFF9FAFB),
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(8),
                          child: const Icon(Icons.notifications_none_rounded, size: 20, color: kTextPrimary),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 20),

                // Illustration placeholder
                Center(
                  child: Container(
                    width: 130,
                    height: 90,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF5FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE9D5FF), width: 1.5),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(Icons.web_asset_rounded, size: 40, color: kPrimaryColor),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.add_circle_outline, size: 16, color: kPrimaryColor),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.check_circle_outline, size: 16, color: kPrimaryColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Start building your marketplace\npresence',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: kTextPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Complete your listings to start receiving bookings\nfrom users.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: kTextSecondary, height: 1.4),
                ),

                const SizedBox(height: 32),

                // Complete Your Setup
                const Text('Complete Your Setup', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kTextPrimary)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 220,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      if (_hasDashboardService(vendor, 'Studios')) ...[
                        _SetupCard(
                          title: 'Complete Your Studio\nListing',
                          subtitle: 'Add your studio details,\npricing, and availability.',
                          buttonText: 'Add Studio',
                          onTap: onCreateListing,
                        ),
                        const SizedBox(width: 16),
                      ],
                      if (_hasDashboardService(vendor, 'Equipment')) ...[
                        _SetupCard(
                          title: 'Complete Your Equipment\nListing',
                          subtitle: 'Add your equipment details,\npricing, and availability.',
                          buttonText: 'Add Equipment',
                          onTap: onCreateEquipment,
                        ),
                        const SizedBox(width: 16),
                      ],
                      if (_hasDashboardService(vendor, 'Manpower')) ...[
                        _SetupCard(
                          title: 'Complete Your Manpower\nListing',
                          subtitle: 'Add manpower details,\npricing, and availability.',
                          buttonText: 'Add Service',
                          onTap: onCreateManpower,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Why complete your listings?
                const Text('Why complete your listings?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kTextPrimary)),
                const SizedBox(height: 16),
                const _WhyCompleteRow(
                  icon: Icons.grid_view_rounded,
                  title: 'Get discovered by users',
                  desc: 'Your listings appear in user searches and category feeds.',
                ),
                const SizedBox(height: 12),
                const _WhyCompleteRow(
                  icon: Icons.notifications_none_rounded,
                  title: 'Receive instant bookings',
                  desc: 'Enable instant booking and get confirmed without manual approval.',
                ),
                const SizedBox(height: 12),
                const _WhyCompleteRow(
                  icon: Icons.home_outlined,
                  title: 'Manage everything here',
                  desc: 'Track bookings, earnings, and reviews from one dashboard.',
                ),

                const SizedBox(height: 32),

                // How bookings work
                const Text('How bookings work', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kTextPrimary)),
                const SizedBox(height: 16),
                const Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _BookingPill(text: 'Pickup-only equipment'),
                    _BookingPill(text: 'Instant booking enabled'),
                    _BookingPill(text: 'Category-specific bookings'),
                  ],
                ),

                const SizedBox(height: 32),

                // Bookings Placeholder
                const Text('Bookings', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kTextPrimary)),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => onNavigate(2),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF3F4F6)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFAF5FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.calendar_today_outlined, color: kPrimaryColor, size: 24),
                        ),
                        const SizedBox(height: 16),
                        const Text('No bookings yet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kTextPrimary)),
                        const SizedBox(height: 8),
                        const Text(
                          'Bookings will appear here once your listings go\nlive.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: kTextSecondary, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onTap;

  const _SetupCard({
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kTextPrimary, height: 1.2)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: kTextSecondary, height: 1.4)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('Not Started', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFFEA580C))),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: kPrimaryColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(buttonText, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhyCompleteRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _WhyCompleteRow({required this.icon, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF5FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: kPrimaryColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextPrimary)),
                const SizedBox(height: 4),
                Text(desc, style: const TextStyle(fontSize: 12, color: kTextSecondary, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingPill extends StatelessWidget {
  final String text;

  const _BookingPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: kPrimaryColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kTextPrimary)),
        ],
      ),
    );
  }
}

// â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• 
// STATE 2 â€“ Active Dashboard
// â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• â• 
class _ActiveDashboard extends StatelessWidget {
  final VendorModel? vendor;
  final int unreadCount;
  final List<Map<String, dynamic>> listings;
  final List<Map<String, dynamic>> bookings;
  final List<Map<String, dynamic>> reviews;
  final void Function(int) onNavigate;
  final VoidCallback onCreateListing;
  final VoidCallback onCreateEquipment;
  final VoidCallback onCreateManpower;
  final void Function(Map<String, dynamic>) onEditListing;

  const _ActiveDashboard({
    this.vendor,
    this.unreadCount = 0,
    required this.listings,
    required this.bookings,
    required this.reviews,
    required this.onNavigate,
    required this.onCreateListing,
    required this.onCreateEquipment,
    required this.onCreateManpower,
    required this.onEditListing,
  });

  @override
  Widget build(BuildContext context) {
    int totalBookings = bookings.where((b) {
      final s = b['status']?.toString().toLowerCase() ?? '';
      return s == 'completed';
    }).length;
    int activeListings = listings.where((l) => (l['status']?.toString().toLowerCase() ?? '') == 'active').length;
    int inactiveListings = listings.where((l) => (l['status']?.toString().toLowerCase() ?? '') != 'active').length;
    
    // Earnings calculation based on credited deposits
    double thisMonthEarnings = 0;
    double lastMonthEarnings = 0;
    
    final now = DateTime.now();
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    final lastMonthEnd = DateTime(now.year, now.month, 0);

    // Bookings count for trend
    int thisMonthBookingsCount = bookings.where((b) {
      final s = b['status']?.toString().toLowerCase() ?? '';
      if (s != 'completed') return false;
      final dateStr = (b['start_date'] ?? b['date'])?.toString() ?? '';
      try {
        final bDate = DateTime.parse(dateStr);
        return bDate.isAfter(thisMonthStart) || bDate.isAtSameMomentAs(thisMonthStart);
      } catch (_) {
        return false;
      }
    }).length;

    int lastMonthBookingsCount = bookings.where((b) {
      final s = b['status']?.toString().toLowerCase() ?? '';
      if (s != 'completed') return false;
      final dateStr = (b['start_date'] ?? b['date'])?.toString() ?? '';
      try {
        final bDate = DateTime.parse(dateStr);
        return (bDate.isAfter(lastMonthStart) || bDate.isAtSameMomentAs(lastMonthStart)) &&
               (bDate.isBefore(lastMonthEnd) || bDate.isAtSameMomentAs(lastMonthEnd));
      } catch (_) {
        return false;
      }
    }).length;

    double bookingsTrend = 0;
    if (lastMonthBookingsCount > 0) {
      bookingsTrend = ((thisMonthBookingsCount - lastMonthBookingsCount) / lastMonthBookingsCount) * 100;
    } else if (thisMonthBookingsCount > 0) {
      bookingsTrend = 100;
    }
    String bookingsTrendText = bookingsTrend >= 0 ? '+${bookingsTrend.toStringAsFixed(0)}%' : '${bookingsTrend.toStringAsFixed(0)}%';

    // Prepare 6 months chart data
    List<Map<String, dynamic>> monthlyChart = [];
    for (int i = 5; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      monthlyChart.add({
        'date': m,
        'label': DateFormat('MMM').format(m),
        'earnings': 0.0,
      });
    }

    for (var b in bookings) {
      final depositAmt = double.tryParse(b['deposit_amount']?.toString() ?? '0') ?? 0;
      final depositStatus = b['deposit_status']?.toString() ?? '';
      if (depositStatus == 'released_to_vendor' && depositAmt > 0) {
        final dateStr = (b['start_date'] ?? b['date'])?.toString() ?? '';
        DateTime? bDate;
        try {
          bDate = DateTime.parse(dateStr);
        } catch (_) {}

        if (bDate != null) {
          // This month vs Last month
          if (bDate.isAfter(thisMonthStart) || bDate.isAtSameMomentAs(thisMonthStart)) {
            thisMonthEarnings += depositAmt;
          } else if ((bDate.isAfter(lastMonthStart) || bDate.isAtSameMomentAs(lastMonthStart)) &&
                     (bDate.isBefore(lastMonthEnd) || bDate.isAtSameMomentAs(lastMonthEnd))) {
            lastMonthEarnings += depositAmt;
          }

          // Distribute into 6-month chart
          for (var item in monthlyChart) {
            final DateTime mDate = item['date'];
            if (bDate.year == mDate.year && bDate.month == mDate.month) {
              item['earnings'] = (item['earnings'] as double) + depositAmt;
              break;
            }
          }
        }
      }
    }

    double earningsTrend = 0;
    if (lastMonthEarnings > 0) {
      earningsTrend = ((thisMonthEarnings - lastMonthEarnings) / lastMonthEarnings) * 100;
    } else if (thisMonthEarnings > 0) {
      earningsTrend = 100; // infinite growth
    }

    String trendText = earningsTrend >= 0 ? '+${earningsTrend.toStringAsFixed(1)}%' : '${earningsTrend.toStringAsFixed(1)}%';
    Color trendColor = earningsTrend >= 0 ? const Color(0xFF059669) : const Color(0xFFDC2626);
    IconData trendIcon = earningsTrend >= 0 ? Icons.trending_up : Icons.trending_down;

    // Find max earnings for chart scaling
    double maxMonthlyEarning = monthlyChart.map((e) => e['earnings'] as double).reduce((a, b) => a > b ? a : b);
    if (maxMonthlyEarning == 0) maxMonthlyEarning = 1; // avoid division by zero

    int totalReviews = reviews.length;
    double rating = 5.0;
    if (reviews.isNotEmpty) {
      double sum = 0;
      for (var r in reviews) {
        sum += double.tryParse(r['rating']?.toString() ?? '5') ?? 5.0;
      }
      rating = sum / reviews.length;
    }


    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // App Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: kPrimaryColor,
                    radius: 22,
                    backgroundImage: vendor?.profilePhoto != null && vendor!.profilePhoto!.isNotEmpty
                        ? NetworkImage(vendor!.profilePhoto!)
                        : null,
                    child: vendor?.profilePhoto != null && vendor!.profilePhoto!.isNotEmpty
                        ? null
                        : Text(
                            _vendorInitial(vendor),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Good Morning,\n${_vendorFirstName(vendor)}',
                             style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kTextPrimary, height: 1.2)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF5FF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Multi-Service Provider', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: kPrimaryColor)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Available', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF059669))),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => context.push('/notifications'),
                    child: Stack(
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: Color(0xFFF9FAFB),
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(8),
                          child: const Icon(Icons.notifications_none_rounded, size: 20, color: kTextPrimary),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 10),
                
                // Stat Cards
                Row(
                  children: [
                    Expanded(child: _StatCard(
                      icon: Icons.calendar_today_outlined, 
                      iconColor: kPrimaryColor, 
                      iconBg: const Color(0xFFFAF5FF),
                      title: 'Total Bookings', 
                      value: '$totalBookings', 
                      subValue: '+$thisMonthBookingsCount this month', 
                      subValueColor: kPrimaryColor,
                      trend: bookingsTrendText,
                      onTap: () => onNavigate(2),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _StatCard(
                      icon: Icons.grid_view_rounded, 
                      iconColor: const Color(0xFF3B82F6), 
                      iconBg: const Color(0xFFEFF6FF),
                      title: 'Active Listings', 
                      value: '$activeListings', 
                      subValue: '$inactiveListings inactive', 
                      subValueColor: const Color(0xFF3B82F6),
                      trend: '',
                      onTap: () => onNavigate(1),
                    )),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _StatCard(
                      icon: Icons.account_balance_wallet_outlined, 
                      iconColor: const Color(0xFF10B981), 
                      iconBg: const Color(0xFFECFDF5),
                      title: 'Earnings', 
                      value: '₹${(thisMonthEarnings / 1000).toStringAsFixed(1)}K', 
                      subValue: 'This month', 
                      subValueColor: const Color(0xFF10B981),
                      trend: trendText,
                      onTap: () => onNavigate(3),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _StatCard(
                      icon: Icons.star_rounded, 
                      iconColor: const Color(0xFFF59E0B), 
                      iconBg: const Color(0xFFFFFBEB),
                      title: 'Avg Rating', 
                      value: rating.toStringAsFixed(1), 
                      subValue: '$totalReviews reviews', 
                      subValueColor: const Color(0xFFF59E0B),
                      trend: '',
                      onTap: () => onNavigate(4),
                    )),
                  ],
                ),

                const SizedBox(height: 32),

                // Quick Actions
                const Text('Quick Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTextPrimary)),
                const SizedBox(height: 16),
                if (_hasDashboardService(vendor, 'Studios')) ...[
                  _ActionRow(
                    icon: Icons.web_asset_rounded,
                    title: 'Add Studio',
                    desc: 'List a creative studio space',
                    onTap: onCreateListing,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_hasDashboardService(vendor, 'Equipment')) ...[
                  _ActionRow(
                    icon: Icons.camera_alt_outlined,
                    title: 'Add Equipment',
                    desc: 'List gear for rent',
                    onTap: onCreateEquipment,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_hasDashboardService(vendor, 'Manpower')) ...[
                  _ActionRow(
                    icon: Icons.groups_outlined,
                    title: 'Add Manpower',
                    desc: 'List crew, staff or talent',
                    onTap: onCreateManpower,
                  ),
                ],

                const SizedBox(height: 32),

                // Your Bookings
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Upcoming Bookings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTextPrimary)),
                    GestureDetector(
                      onTap: () => onNavigate(2),
                      child: const Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kPrimaryColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Builder(builder: (_) {
                  // Filter to only upcoming bookings matching the bookings screen tab
                  final activeBookings = bookings.where((b) {
                    final s = (b['status'] ?? '').toString().toLowerCase();
                    final paymentStatus = b['payment_status']?.toString().toLowerCase() ?? '';
                    return paymentStatus == 'paid' && (s == 'pending' || s == 'upcoming' || s == 'not_accepted');
                  }).take(3).toList();

                  if (activeBookings.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(color: Color(0xFFFAF5FF), shape: BoxShape.circle),
                            child: const Icon(Icons.calendar_today_outlined, color: kPrimaryColor, size: 24),
                          ),
                          const SizedBox(height: 12),
                          const Text('No upcoming bookings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kTextPrimary)),
                          const SizedBox(height: 6),
                          const Text(
                            'Bookings from users will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: kTextSecondary),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: activeBookings.map((b) {
                      final statusRaw = (b['status'] ?? 'pending').toString().toLowerCase();
                      final title = b['item_name'] ?? 'Booking';
                      final usersObj = b['users'];
                      final customerName = (usersObj is Map ? usersObj['name'] : null) ?? 'Customer';
                      final date = b['date'] ?? '';
                      final time = '${b['start_time'] ?? ''} - ${b['end_time'] ?? ''}';

                      final String statusLabel;
                      final Color statusBgColor;
                      final Color statusTextColor;
                      if (statusRaw == 'confirmed' || statusRaw == 'ongoing') {
                        statusLabel = 'Ongoing';
                        statusBgColor = const Color(0xFFECFDF5);
                        statusTextColor = const Color(0xFF059669);
                      } else {
                        statusLabel = 'Upcoming';
                        statusBgColor = const Color(0xFFFFF7ED);
                        statusTextColor = const Color(0xFFEA580C);
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: _UpcomingBookingCard(
                          color: const Color(0xFFC0A6D9),
                          tagText: 'Booking',
                          tagColor: const Color(0xFFFAF5FF),
                          tagTextColor: kPrimaryColor,
                          statusText: statusLabel,
                          statusColor: statusBgColor,
                          statusTextColor: statusTextColor,
                          title: title.toString(),
                          time: '$date · $time',
                          customer: 'Customer: $customerName',
                          imageUrl: b['image_1']?.toString(),
                          onTap: () => onNavigate(2),
                        ),
                      );
                    }).toList(),
                  );
                }),
                const SizedBox(height: 32),

                // Your Listings
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Your Listings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTextPrimary)),
                    GestureDetector(
                      onTap: () => onNavigate(1),
                      child: const Text('Manage', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kPrimaryColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (listings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Text('No active listings', style: TextStyle(color: kTextSecondary)),
                  )
                else
                  ...listings.take(3).map((l) {
                    final cat = (l['category'] ?? 'Studio').toString();
                    final isEquipment = cat.toLowerCase() == 'equipment';
                    final isService = cat.toLowerCase() == 'manpower' || cat.toLowerCase() == 'service';
                    
                    final color = isEquipment ? const Color(0xFFA5C9DD) : isService ? const Color(0xFFA5D9A5) : const Color(0xFFC0A6D9);
                    final priceSuffix = isEquipment ? '/day' : isService ? '/event' : '/hr';
                    final status = (l['status'] ?? 'Active').toString();
                    final isActive = status.toLowerCase() == 'active';
                    
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: _ListingCard(
                        color: color,
                        title: l['listing_title']?.toString() ?? 'Untitled',
                        category: cat,
                        status: status,
                        statusColor: isActive ? const Color(0xFF059669) : const Color(0xFFDC2626),
                        price: '₹${l['price_per_hour'] ?? 0}$priceSuffix',
                        imageUrl: l['image_1']?.toString(),
                        onEdit: () => onEditListing(l),
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => ViewListingScreen(listing: l)));
                        },
                      ),
                    );
                  }).toList(),

                const SizedBox(height: 32),

                // Earnings Overview
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Earnings Overview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTextPrimary)),
                    GestureDetector(
                      onTap: () => onNavigate(3),
                      child: const Text('View Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kPrimaryColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF3F4F6)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('This Month', style: TextStyle(fontSize: 12, color: kTextSecondary)),
                              const SizedBox(height: 4),
                              Text('₹${thisMonthEarnings.toStringAsFixed(0)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kTextPrimary)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(trendIcon, size: 14, color: trendColor),
                                  const SizedBox(width: 4),
                                  Text('$trendText from last month', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: trendColor)),
                                ],
                              )
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Last Month', style: TextStyle(fontSize: 12, color: kTextSecondary)),
                              const SizedBox(height: 4),
                              Text('₹${lastMonthEarnings.toStringAsFixed(0)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kTextPrimary)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: monthlyChart.map((mc) {
                          final label = mc['label'] as String;
                          final earning = mc['earnings'] as double;
                          final isCurrentMonth = label == DateFormat('MMM').format(now);
                          final height = (earning / maxMonthlyEarning) * 50.0;
                          return _ChartBar(
                            height: earning == 0 ? 4 : height.clamp(4.0, 50.0),
                            label: label,
                            color: isCurrentMonth ? kPrimaryColor : const Color(0xFFF3E8FF),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Recent Reviews
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Recent Reviews', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTextPrimary)),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewsScreen(vendor: vendor?.toJson(), reviews: reviews))),
                      child: const Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kPrimaryColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (reviews.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF3F4F6)),
                    ),
                    child: Column(
                      children: const [
                        Icon(Icons.star_border_rounded, size: 28, color: Color(0xFFD1D5DB)),
                        SizedBox(height: 12),
                        Text('No reviews yet', style: TextStyle(fontWeight: FontWeight.w800, color: kTextPrimary)),
                        SizedBox(height: 4),
                        Text('Reviews from users will appear here', style: TextStyle(fontSize: 12, color: kTextSecondary)),
                      ],
                    ),
                  )
                else
                  ...reviews.take(3).map((r) {
                    final userName = (r['user_name'] ?? 'User').toString();
                    final cat = (r['listing_category'] ?? 'Listing').toString();
                    final initial = userName.isNotEmpty ? userName[0].toUpperCase() : 'U';
                    final text = (r['review_text'] ?? '').toString();
                    final ratingVal = r['rating']?.toString() ?? '5';
                    final images = r['images'] as List<dynamic>?;
                    
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: _ReviewCard(
                        initials: initial,
                        name: userName,
                        tag: '$cat ★ $ratingVal',
                        review: text,
                        images: images,
                        onTap: () {
                          onNavigate(4);
                        },
                      ),
                    );
                  }).toList(),

                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String value;
  final String subValue;
  final Color subValueColor;
  final String trend;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.value,
    required this.subValue,
    required this.subValueColor,
    required this.trend,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isNegative = trend.startsWith('-');
    final trendColor = isNegative ? const Color(0xFFDC2626) : const Color(0xFF059669);
    final trendIcon = isNegative ? Icons.trending_down : Icons.trending_up;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              if (trend.isNotEmpty)
                Row(
                  children: [
                    Icon(trendIcon, size: 12, color: trendColor),
                    const SizedBox(width: 2),
                    Text(trend, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: trendColor)),
                  ],
                )
            ],
          ),
          const SizedBox(height: 16),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kTextPrimary)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 12, color: kTextSecondary)),
          const SizedBox(height: 8),
          Text(subValue, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: subValueColor)),
        ],
      ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final VoidCallback onTap;

  const _ActionRow({required this.icon, required this.title, required this.desc, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: kPrimaryColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTextPrimary)),
                  const SizedBox(height: 2),
                  Text(desc, style: const TextStyle(fontSize: 12, color: kTextSecondary)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, size: 18, color: Color(0xFFD1D5DB)),
          ],
        ),
      ),
    );
  }
}

class _UpcomingBookingCard extends StatelessWidget {
  final Color color;
  final String tagText;
  final Color tagColor;
  final Color tagTextColor;
  final String statusText;
  final Color statusColor;
  final Color statusTextColor;
  final String title;
  final String time;
  final String customer;
  final String? imageUrl;
  final VoidCallback? onTap;

  const _UpcomingBookingCard({
    required this.color,
    required this.tagText,
    required this.tagColor,
    required this.tagTextColor,
    required this.statusText,
    required this.statusColor,
    required this.statusTextColor,
    required this.title,
    required this.time,
    required this.customer,
    this.imageUrl,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: IntrinsicHeight(
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6)),
          ),
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 80,
              constraints: const BoxConstraints(minHeight: 100),
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(15),
                  bottomLeft: Radius.circular(15),
                ),
                image: imageUrl != null && imageUrl!.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(imageUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: imageUrl == null || imageUrl!.isEmpty
                  ? const Center(
                      child: Icon(Icons.image_not_supported, color: Colors.white54, size: 28),
                    )
                  : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTextPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(statusText, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: statusTextColor)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: tagColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(tagText, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: tagTextColor)),
                    ),
                    const SizedBox(height: 6),
                    Text(time, style: const TextStyle(fontSize: 10, color: kTextSecondary)),
                    const SizedBox(height: 2),
                    Text(customer, style: const TextStyle(fontSize: 10, color: kTextSecondary)),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final Color color;
  final String title;
  final String category;
  final String status;
  final Color statusColor;
  final String price;
  final String? imageUrl;
  final VoidCallback onEdit;
  final VoidCallback? onTap;

  const _ListingCard({
    required this.color,
    required this.title,
    required this.category,
    required this.status,
    required this.statusColor,
    required this.price,
    this.imageUrl,
    required this.onEdit,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
              image: imageUrl != null && imageUrl!.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(imageUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: imageUrl == null || imageUrl!.isEmpty
                ? const Center(
                    child: Icon(Icons.web_asset_rounded, color: Colors.white54, size: 24),
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kTextPrimary)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('$category • ', style: const TextStyle(fontSize: 11, color: kTextSecondary)),
                    Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(price, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kTextPrimary)),
              ],
            ),
          ),
          GestureDetector(
            onTap: onEdit,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kPrimaryColor)),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _ChartBar extends StatelessWidget {
  final double height;
  final String label;
  final Color color;

  const _ChartBar({required this.height, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 36,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 10, color: kTextSecondary)),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final String initials;
  final String name;
  final String tag;
  final Color tagColor;
  final Color tagTextColor;
  final Color avatarColor;
  final String review;
  final List<dynamic>? images;
  final VoidCallback? onTap;

  const _ReviewCard({
    required this.initials,
    required this.name,
    required this.tag,
    this.tagColor = const Color(0xFFFAF5FF),
    this.tagTextColor = kPrimaryColor,
    this.avatarColor = kPrimaryColor,
    required this.review,
    this.images,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: avatarColor.withOpacity(0.8),
                child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextPrimary)),
                    Row(
                      children: List.generate(5, (index) => const Icon(Icons.star_rounded, size: 12, color: Color(0xFFF59E0B))),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tagColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(tag, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: tagTextColor)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(review, style: const TextStyle(fontSize: 12, color: kTextSecondary, height: 1.4)),
          if (images != null && images!.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 60,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: images!.length,
                itemBuilder: (context, idx) {
                  final imgUrl = images![idx].toString();
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        imgUrl,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 60,
                            height: 60,
                            color: const Color(0xFFF3F4F6),
                            child: const Icon(Icons.image_not_supported, size: 20, color: Colors.grey),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
      ),
    );
  }
}


class _ProfileTab extends StatelessWidget {
  final VendorModel? vendor;
  final List<Map<String, dynamic>> listings;
  final List<Map<String, dynamic>> bookings;
  final List<Map<String, dynamic>> reviews;
  final VoidCallback onLogout;
  final void Function(int) onNavigate;

  const _ProfileTab({
    this.vendor,
    required this.listings,
    required this.bookings,
    required this.reviews,
    required this.onLogout,
    required this.onNavigate,
  });

  String _vendorFullName(VendorModel? v) {
    if (v == null) return 'Vendor Name';
    final cp = v.contactPerson?.trim() ?? '';
    if (cp.isNotEmpty) return cp;
    return v.companyName ?? 'Vendor Name';
  }

  @override
  Widget build(BuildContext context) {
    double totalEarnings = 0;
    for (var b in bookings) {
      if (b['status'] == 'completed' || b['status'] == 'confirmed') {
        totalEarnings += double.tryParse(b['total_amount']?.toString() ?? '0') ?? 0;
      }
    }

    String earningsStr = '₹0';
    if (totalEarnings >= 100000) {
      earningsStr = '₹${(totalEarnings / 100000).toStringAsFixed(1)}L';
    } else if (totalEarnings >= 1000) {
      earningsStr = '₹${(totalEarnings / 1000).toStringAsFixed(1)}K';
    } else {
      earningsStr = '₹${totalEarnings.toStringAsFixed(0)}';
    }

    final name = _vendorFullName(vendor);
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'V';

    return SingleChildScrollView(
      child: Column(
        children: [
          // Purple Header
          Container(
            padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 50),
            decoration: const BoxDecoration(
              color: Color(0xFF581C87),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: const Color(0xFF7E22CE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
                        image: vendor?.profilePhoto != null && vendor!.profilePhoto!.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(vendor!.profilePhoto!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: vendor?.profilePhoto != null && vendor!.profilePhoto!.isNotEmpty
                          ? null
                          : Center(
                              child: Text(
                                initial,
                                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                name,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: const Color(0xFF10B981).withOpacity(0.5)),
                                ),
                                child: const Text(
                                  'Verified',
                                  style: TextStyle(color: Color(0xFF34D399), fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            vendor?.companyName ?? 'Studio Name, Location',
                            style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8)),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              ...List.generate(5, (index) => const Icon(Icons.star, color: Color(0xFFFBBF24), size: 14)),
                              const SizedBox(width: 6),
                              Text(
                                '${vendor?.averageRating ?? '5.0'} - ${reviews.length} reviews',
                                style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: () {
                              final types = vendor?.serviceTypes?.isNotEmpty == true 
                                  ? vendor!.serviceTypes! 
                                  : ['Studios', 'Equipment', 'Manpower'];
                              if (types.length >= 2) {
                                return ['Multi-service Provider'];
                              }
                              return types;
                            }().map((type) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  type,
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          Transform.translate(
            offset: const Offset(0, -30),
            child: Column(
              children: [
                // Stats Card
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem('${listings.length}', 'Listings', const Color(0xFF7E22CE)),
                      _buildStatItem('${bookings.length}', 'Bookings', const Color(0xFF10B981)),
                      _buildStatItem(earningsStr, 'Earnings', const Color(0xFFF59E0B)),
                      _buildStatItem('${vendor?.averageRating ?? '5.0'}★', 'Rating', const Color(0xFF7E22CE)),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Quick Actions
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'QUICK ACTIONS',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kTextSecondary, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildQuickActionBtn(Icons.person_outline, 'Edit\nProfile', () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessProfileScreen(vendor: vendor)));
                          }),
                          _buildQuickActionBtn(Icons.shield_outlined, 'Documents', () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const VerificationScreen()));
                          }),
                          _buildQuickActionBtn(Icons.credit_card_outlined, 'Payout', () => onNavigate(3)),
                          _buildQuickActionBtn(Icons.calendar_today_outlined, 'Availability', () {
                            context.push('/availability-dashboard');
                          }),
                          _buildQuickActionBtn(Icons.star_outline, 'Reviews', () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewsScreen(vendor: vendor?.toJson(), reviews: reviews)));
                          }),
                        ],
                      )
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Settings
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SETTINGS',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kTextSecondary, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF3F4F6)),
                        ),
                        child: Column(
                          children: [
                            _buildSettingRow(Icons.person_outline, 'Business Profile', 'Name, bio, contact, location', () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessProfileScreen(vendor: vendor)));
                            }),
                            _buildDivider(),
                            _buildSettingRow(Icons.shield_outlined, 'Verification & Documents', '3 of 5 verified', () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const VerificationScreen()));
                            }),
                            _buildDivider(),
                            _buildSettingRow(Icons.notifications_none, 'Notification Settings', 'Bookings, payouts, reviews', () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()));
                            }),
                            _buildDivider(),
                            _buildSettingRow(Icons.calendar_today_outlined, 'Availability Management', 'Working hours, vacation mode', () {
                              context.push('/availability-dashboard');
                            }),
                            _buildDivider(),
                            _buildSettingRow(Icons.star_outline, 'Reviews & Reputation', '${vendor?.averageRating ?? '5.0'} avg · ${reviews.length} reviews', () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewsScreen(vendor: vendor?.toJson(), reviews: reviews)));
                            }),
                            _buildDivider(),
                            _buildSettingRow(Icons.help_outline, 'Support & Help', 'FAQs, contact, report issue', () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportHelpScreen()));
                            }),
                            _buildDivider(),
                            _buildSettingRow(Icons.settings_outlined, 'Account Settings', 'Language, privacy, security', () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => AccountSettingsScreen(onLogout: onLogout)));
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Log Out
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: InkWell(
                    onTap: onLogout,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.logout, size: 18, color: Color(0xFFEF4444)),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Text('Log Out', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFEF4444))),
                          ),
                          const Icon(Icons.chevron_right, size: 18, color: Color(0xFF9CA3AF)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label, Color valueColor) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: valueColor),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: kTextSecondary, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildQuickActionBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Center(
              child: Icon(icon, color: const Color(0xFF7E22CE), size: 24),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: kTextPrimary, fontWeight: FontWeight.w600, height: 1.2),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() => const Divider(height: 1, thickness: 1, color: Color(0xFFF3F4F6), indent: 56);

  Widget _buildSettingRow(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFAF5FF),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: const Color(0xFF7E22CE)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 11, color: kTextSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFF9CA3AF)),
          ],
        ),
      ),
    );
  }
}

class _SetupCarousel extends StatelessWidget {
  final VoidCallback onCreateListing;
  const _SetupCarousel({required this.onCreateListing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kPrimaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text('Create your first listing to start earning!'),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: onCreateListing,
            child: const Text('Create Listing'),
          ),
        ],
      ),
    );
  }
}

class _MockEarningsChart extends StatelessWidget {
  final double totalEarnings;
  const _MockEarningsChart({required this.totalEarnings});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('This Month', style: TextStyle(fontSize: 10, color: kTextSecondary)),
          const SizedBox(height: 4),
          Text('₹${totalEarnings.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kTextPrimary)),
        ],
      ),
    );
  }
}

class _MockReviewCard extends StatelessWidget {
  final String name;
  final int rating;
  final String tag;
  final String text;
  final String letter;
  final Color? color;

  const _MockReviewCard({
    required this.name,
    required this.rating,
    required this.tag,
    required this.text,
    required this.letter,
    this.color = kPrimaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(backgroundColor: color, child: Text(letter, style: const TextStyle(color: Colors.white))),
              const SizedBox(width: 10),
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.bold))),
              Row(children: List.generate(rating, (index) => const Icon(Icons.star, color: Colors.orange, size: 16))),
            ],
          ),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(fontSize: 12, color: kTextSecondary)),
        ],
      ),
    );
  }
}

