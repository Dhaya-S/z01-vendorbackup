import 'package:flutter/material.dart';
import '../../core/constants.dart';
import 'booking_details_screen.dart';
import 'reschedule_booking_screen.dart';

class BookingsTab extends StatefulWidget {
  final List<Map<String, dynamic>> bookings;
  final VoidCallback onRefresh;

  const BookingsTab({super.key, required this.bookings, required this.onRefresh});

  @override
  State<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<BookingsTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showSearch = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase().trim());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filterBookings(String tab) {
    final filtered = widget.bookings.where((b) {
      final s = b['status']?.toString().toLowerCase() ?? '';
      bool matchesTab;
      switch (tab) {
        case 'upcoming':
          final paymentStatus = b['payment_status']?.toString().toLowerCase() ?? '';
          matchesTab = paymentStatus == 'paid' && (s == 'pending' || s == 'upcoming' || s == 'not_accepted');
          break;
        case 'ongoing':
          matchesTab = s == 'confirmed' || s == 'ongoing';
          break;
        case 'completed':
          matchesTab = s == 'completed';
          break;
        case 'cancelled':
          matchesTab = s == 'cancelled' || s == 'canceled';
          break;
        default:
          matchesTab = false;
      }
      if (!matchesTab) return false;
      if (_searchQuery.isEmpty) return true;
      // Search by listing name or customer name
      final itemName = (b['item_name'] ?? b['listing_title'] ?? '').toString().toLowerCase();
      final usersObj = b['users'];
      final customerName = ((usersObj is Map ? usersObj['name'] : null) ?? b['customer_name'] ?? '').toString().toLowerCase();
      return itemName.contains(_searchQuery) || customerName.contains(_searchQuery);
    }).toList();
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // App Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Bookings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kTextPrimary)),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _showSearch = !_showSearch;
                              if (!_showSearch) {
                                _searchController.clear();
                              }
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _showSearch ? kPrimaryColor : const Color(0xFFF9FAFB),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.search, size: 20, color: _showSearch ? Colors.white : kTextPrimary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Search bar — slides in when search is toggled
                if (_showSearch) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search by listing or customer name...',
                      hintStyle: const TextStyle(fontSize: 13, color: kTextSecondary),
                      prefixIcon: const Icon(Icons.search, color: kTextSecondary, size: 18),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? GestureDetector(
                              onTap: () => _searchController.clear(),
                              child: const Icon(Icons.close, size: 18, color: kTextSecondary),
                            )
                          : null,
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Tabs
          TabBar(
            controller: _tabController,
            labelPadding: EdgeInsets.zero,
            labelColor: const Color(0xFF7E22CE),
            unselectedLabelColor: kTextSecondary,
            indicatorColor: const Color(0xFF7E22CE),
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: const [
              Tab(text: 'Upcoming'),
              Tab(text: 'Ongoing'),
              Tab(text: 'Completed'),
              Tab(text: 'Cancelled'),
            ],
          ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildBookingList(_filterBookings('upcoming')),
                _buildBookingList(_filterBookings('ongoing')),
                _buildBookingList(_filterBookings('completed')),
                _buildBookingList(_filterBookings('cancelled')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingList(List<Map<String, dynamic>> list) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.event_busy, size: 64, color: Color(0xFFE5E7EB)),
            const SizedBox(height: 16),
            Text('No bookings found', style: TextStyle(color: kTextSecondary, fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => widget.onRefresh(),
      color: kPrimaryColor,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final booking = list[index];
          return _BookingCardFull(booking: booking, onRefresh: widget.onRefresh);
        },
      ),
    );
  }
}

class _BookingCardFull extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback onRefresh;
  const _BookingCardFull({required this.booking, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    // 'item_name' is the alias returned by the vendor dashboard / findByVendor endpoint
    final title = booking['item_name'] ?? booking['listing_title'] ?? booking['listing_category'] ?? 'Listing';
    final category = booking['listing_category']?.toString() ?? 'Studio';
    final isStudio = category.toLowerCase() == 'studio';
    final isEquipment = category.toLowerCase() == 'equipment';

    final Color leftColor = isStudio ? const Color(0xFFC4B5FD) : isEquipment ? const Color(0xFF93C5FD) : const Color(0xFF6EE7B7);
    final String tagText = isStudio ? 'Studio' : isEquipment ? 'Equipment' : 'Service';
    final Color tagColor = isStudio ? const Color(0xFFA855F7) : isEquipment ? const Color(0xFF3B82F6) : const Color(0xFF10B981);
    final Color tagBg = isStudio ? const Color(0xFFFAF5FF) : isEquipment ? const Color(0xFFEFF6FF) : const Color(0xFFECFDF5);
    // Prefer pre-formatted 'date' field; fall back to splitting the raw ISO timestamp
    final String dateStr = booking['date'] ?? (booking['start_date'] != null ? booking['start_date'].toString().split('T')[0] : 'Today');
    
    // Formatting date (e.g. May 25, 2026)
    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      formattedDate = '${months[d.month - 1]} ${d.day}, ${d.year}';
    } catch (_) {}

    final String timeStr = booking['start_time'] ?? '00:00';
    final String duration = booking['duration'] != null ? '${booking['duration']} hrs' : '';
    // 'total_price' is the alias; fall back to 'total_amount'
    final String amount = booking['total_price'] != null
        ? '₹${booking['total_price']}'
        : booking['total_amount'] != null
            ? '₹${booking['total_amount']}'
            : '';
    // 'users' is a JSON object { name, email, phone } from the backend JOIN
    final usersObj = booking['users'];
    final String customerName = (usersObj is Map ? usersObj['name'] : null)
        ?? booking['customer_name']
        ?? 'Customer';

    final String statusRaw = booking['status']?.toString().toLowerCase() ?? 'pending';
    String status = 'Upcoming';
    Color statusBg = const Color(0xFFFEF3C7);
    Color statusFg = const Color(0xFFD97706);

    if (statusRaw == 'confirmed' || statusRaw == 'ongoing') {
      status = 'Ongoing';
      statusBg = const Color(0xFFD1FAE5);
      statusFg = const Color(0xFF059669);
    } else if (statusRaw == 'completed') {
      status = 'Completed';
      statusBg = const Color(0xFFE0E7FF);
      statusFg = const Color(0xFF4338CA);
    } else if (statusRaw == 'cancelled' || statusRaw == 'canceled') {
      status = 'Cancelled';
      statusBg = const Color(0xFFFEE2E2);
      statusFg = const Color(0xFFDC2626);
    }
    // else: pending / not_accepted / upcoming → stays as 'Upcoming' (amber)

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ]
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 80,
                  height: 90,
                  decoration: BoxDecoration(
                    color: leftColor,
                    borderRadius: BorderRadius.circular(12),
                    image: booking['image_1'] != null && booking['image_1'].toString().isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(booking['image_1']),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: booking['image_1'] == null || booking['image_1'].toString().isEmpty
                      ? const Icon(Icons.image_not_supported, color: Colors.white54)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kTextPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(12)),
                            child: Text(status, style: TextStyle(color: statusFg, fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: tagBg, borderRadius: BorderRadius.circular(8)),
                        child: Text(tagText, style: TextStyle(color: tagColor, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '$customerName · $formattedDate',
                        style: const TextStyle(fontSize: 12, color: kTextSecondary, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            '$timeStr · $duration · ',
                            style: const TextStyle(fontSize: 12, color: kTextSecondary, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            amount,
                            style: const TextStyle(fontSize: 13, color: kTextPrimary, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final refreshNeeded = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (_) => BookingDetailsScreen(booking: booking)),
                      );
                      if (refreshNeeded == true) onRefresh();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFFA855F7)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('View Details', style: TextStyle(color: Color(0xFF7E22CE), fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
