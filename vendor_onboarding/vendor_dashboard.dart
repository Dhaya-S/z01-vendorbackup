import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'vendor_login_page.dart';
import 'listings_page.dart';

class VendorDashboard extends StatefulWidget {
  const VendorDashboard({super.key});

  @override
  State<VendorDashboard> createState() => _VendorDashboardState();
}

class _VendorDashboardState extends State<VendorDashboard> {
  final supabase = Supabase.instance.client;
  Map<String, dynamic>? _vendor;
  bool _isLoading = true;
  String _selectedNav = 'Dashboard';

  @override
  void initState() {
    super.initState();
    _loadVendorData();
  }

  Future<void> _loadVendorData() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final data = await supabase
          .from('vendors')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (mounted) {
        print("Vendor loaded: ${data?['id']} - ${data?['company_name']}");
        setState(() {
          _vendor = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    await supabase.auth.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const VendorLoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Color(0xFF673AB7))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FC),
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: _buildMainContent(),
          ),
        ],
      ),
    );
  }

  // ─── SIDEBAR ───
  Widget _buildSidebar() {
    return Container(
      width: 220,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              "Z01 Vendor Portal",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF673AB7),
              ),
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 8),

          _buildNavItem(Icons.dashboard, "Dashboard"),
          _buildNavItem(Icons.inventory_2, "Listings"),
          _buildNavItem(Icons.calendar_today, "Bookings"),
          _buildNavItem(Icons.payments, "Payments"),
          _buildNavItem(Icons.settings, "Account Settings"),

          const Spacer(),
          const Divider(height: 1),
          _buildNavItem(Icons.logout, "Logout", isLogout: true),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, {bool isLogout = false}) {
    final isActive = _selectedNav == label;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (isLogout) {
              _logout();
            } else {
              setState(() => _selectedNav = label);
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFF673AB7) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isActive
                      ? Colors.white
                      : (isLogout ? Colors.grey[600] : Colors.grey[700]),
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color: isActive
                        ? Colors.white
                        : (isLogout ? Colors.grey[600] : Colors.grey[800]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── MAIN CONTENT ───
  Widget _buildMainContent() {
    switch (_selectedNav) {
      case 'Listings':
        return const ListingsPage();
      default:
        return _buildDashboardContent();
    }
  }

  // ─── DASHBOARD CONTENT ───
  Widget _buildDashboardContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Welcome back, ${_vendor?['contact_person'] ?? 'Vendor'}!",
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Here's what's happening with your business today",
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                ],
              ),
              // "Today" dropdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    Text("Today", style: TextStyle(fontSize: 13, color: Colors.grey[700])),
                    const SizedBox(width: 8),
                    Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.grey[600]),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // "Performance Overview" Section
          const Text(
            "Performance Overview",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              // 4 stat cards
              _buildStatCard("18", "Active Bookings", "+3", Icons.calendar_today, const Color(0xFF673AB7)),
              const SizedBox(width: 12),
              _buildStatCard("2.4%", "Cancellation Rate", "-0.8%", Icons.percent, const Color(0xFFFF9800)),
              const SizedBox(width: 12),
              _buildStatCard("4.8", "Average Rating", "+0.2", Icons.star, const Color(0xFFFFC107)),
              const SizedBox(width: 12),
              _buildStatCard("68%", "Conversion Rate", "+5%", Icons.trending_up, const Color(0xFF4CAF50)),
              const SizedBox(width: 12),

              // Quick Actions Card
              Container(
                width: 180,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[100]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Quick Actions", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 12),
                    _buildQuickAction(Icons.add, "Create Listing"),
                    const SizedBox(height: 8),
                    _buildQuickAction(Icons.local_offer, "Create Promo"),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Bottom Row: Recent Bookings + Notifications
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Recent Bookings
              Expanded(
                flex: 3,
                child: _buildRecentBookingsCard(),
              ),
              const SizedBox(width: 16),
              // Notifications
              Expanded(
                flex: 2,
                child: _buildNotificationsCard(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── STAT CARD ───
  Widget _buildStatCard(String value, String label, String change, IconData icon, Color color) {
    final isPositive = !change.startsWith('-');

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[100]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                Icon(
                  isPositive ? Icons.trending_up : Icons.trending_down,
                  color: isPositive ? Colors.green : Colors.red,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
            Text(
              change,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isPositive ? Colors.green : Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label) {
    return InkWell(
      onTap: () {
        if (label == "Create Listing") {
          setState(() => _selectedNav = 'Listings');
        }
      },
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF673AB7)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF673AB7))),
        ],
      ),
    );
  }

  // ─── RECENT BOOKINGS CARD ───
  Widget _buildRecentBookingsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Recent Bookings", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text("Latest booking requests and confirmations", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
              TextButton(
                onPressed: () {},
                child: const Text("View All", style: TextStyle(fontSize: 12, color: Color(0xFF673AB7))),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildBookingRow("BK-1234", "Confirmed", "John Smith • Studio A", "Jan 8, 2026", "₹850"),
          const Divider(height: 24),
          _buildBookingRow("BK-1235", "Pending", "Sarah Johnson • Camera Kit Pro", "Jan 9, 2026", "₹850"),
          const Divider(height: 24),
          _buildBookingRow("BK-1234", "Confirmed", "Mike Davis • Studio B", "Jan 10, 2026", "₹850"),
          const Divider(height: 24),
          _buildBookingRow("BK-1237", "Tentative", "Emma Wilson • Lighting Package", "Jan 11, 2026", "₹850"),
        ],
      ),
    );
  }

  Widget _buildBookingRow(String id, String status, String detail, String date, String amount) {
    Color statusColor;
    switch (status) {
      case 'Confirmed':
        statusColor = Colors.green;
        break;
      case 'Pending':
        statusColor = Colors.orange;
        break;
      case 'Tentative':
        statusColor = Colors.blue;
        break;
      default:
        statusColor = Colors.grey;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(status, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(detail, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            Text(date, style: TextStyle(fontSize: 11, color: Colors.grey[400])),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child: const Text("View", style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ],
    );
  }

  // ─── NOTIFICATIONS CARD ───
  Widget _buildNotificationsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Notifications", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const Text("Recent updates", style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 16),
          _buildNotifItem(Icons.attach_money, Colors.green, "Pending Payout", "₹4,250 ready for withdrawal"),
          const SizedBox(height: 12),
          _buildNotifItem(Icons.bookmark_add, Colors.blue, "New Booking Inquiry", "3 new requests awaiting review"),
          const SizedBox(height: 12),
          _buildNotifItem(Icons.error_outline, Colors.red, "Verification Alert", "Update bank details required"),
          const SizedBox(height: 12),
          _buildNotifItem(Icons.star, Colors.amber, "New Review", "You received a 5-star review"),
        ],
      ),
    );
  }

  Widget _buildNotifItem(IconData icon, Color color, String title, String desc) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text(desc, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            ],
          ),
        ),
      ],
    );
  }
}
