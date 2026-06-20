import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/availability_service.dart';
import 'package:intl/intl.dart';
import 'dart:async';

class AvailabilityDashboardScreen extends StatefulWidget {
  const AvailabilityDashboardScreen({super.key});

  @override
  State<AvailabilityDashboardScreen> createState() => _AvailabilityDashboardScreenState();
}

class _AvailabilityDashboardScreenState extends State<AvailabilityDashboardScreen> {
  String _selectedFilter = 'All';
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    // Poll every 10 seconds for real-time updates
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) => _silentRefresh());
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final data = await AvailabilityService().getDashboardStats();
      if (mounted) {
        setState(() {
          _stats = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading availability stats: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _silentRefresh() async {
    try {
      final data = await AvailabilityService().getDashboardStats();
      if (mounted) setState(() => _stats = data);
    } catch (e) {
      // Ignore silent refresh errors
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const SizedBox.shrink(),
        leadingWidth: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Availability', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
            Text(DateFormat('E, d MMM').format(DateTime.now()), style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
        : RefreshIndicator(
            onRefresh: _loadData,
            color: kPrimaryColor,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFilters(),
                  const SizedBox(height: 20),
                  
                  if (_selectedFilter == 'All' || _selectedFilter == 'Studios')
                    _buildCategoryCard('Studio', 'Slot occupancy system', Icons.home_outlined, _stats?['studio'], () {
                      context.push('/category-inventory?category=Studio');
                    }),
                  if (_selectedFilter == 'All' || _selectedFilter == 'Equipment')
                    _buildCategoryCard('Equipment', 'Inventory rental system', Icons.inventory_2_outlined, _stats?['equipment'], () {
                      context.push('/category-inventory?category=Equipment');
                    }),
                  if (_selectedFilter == 'All' || _selectedFilter == 'Manpower')
                    _buildCategoryCard('Manpower', 'Work-hour scheduling', Icons.people_outline, _stats?['manpower'], () {
                      context.push('/category-inventory?category=Manpower');
                    }),

                  const SizedBox(height: 24),
                  const Text('QUICK ACTIONS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildQuickActionCard(
                          icon: Icons.date_range_outlined,
                          title: 'Block Dates',
                          subtitle: 'Entire category',
                          onTap: () => context.push('/block-availability'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildQuickActionCard(
                          icon: Icons.inventory_2_outlined,
                          title: 'Block Product',
                          subtitle: 'Specific listings',
                          onTap: () => context.push('/block-inventory'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  const Text("TODAY'S SCHEDULE", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
                  const SizedBox(height: 12),
                  _buildTodaySchedule(),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildFilters() {
    final filters = ['All', 'Studios', 'Equipment', 'Manpower'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(f, style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
              selected: isSelected,
              onSelected: (val) => setState(() => _selectedFilter = f),
              selectedColor: kPrimaryColor,
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: isSelected ? kPrimaryColor : Colors.grey.shade300),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategoryCard(String title, String subtitle, IconData icon, Map<String, dynamic>? data, VoidCallback onTap) {
    final Map<String, dynamic> safeData = data ?? {};
    
    // Extrapolate keys dynamically based on the category for the UI stat blocks
    String stat1Label = ''; String stat1Val = ''; Color stat1Bg = Colors.white; Color stat1Color = Colors.black;
    String stat2Label = ''; String stat2Val = ''; Color stat2Bg = Colors.white; Color stat2Color = Colors.black;
    String stat3Label = ''; String stat3Val = ''; Color stat3Bg = Colors.white; Color stat3Color = Colors.black;

    if (title == 'Studio') {
      stat1Label = 'Booked Today'; stat1Val = '${safeData['bookedToday'] ?? 0}'; stat1Bg = const Color(0xFFFAF5FF); stat1Color = kPrimaryColor;
      stat2Label = 'Available Slots'; stat2Val = '${safeData['available'] ?? 0}'; stat2Bg = const Color(0xFFF0FDF4); stat2Color = const Color(0xFF16A34A);
      stat3Label = 'Upcoming'; stat3Val = '${safeData['upcoming'] ?? 0}'; stat3Bg = const Color(0xFFF3F4F6); stat3Color = Colors.grey.shade700;
    } else if (title == 'Equipment') {
      stat1Label = 'Available'; stat1Val = '${safeData['available'] ?? 0}'; stat1Bg = const Color(0xFFF0FDF4); stat1Color = const Color(0xFF16A34A);
      stat2Label = 'Active Rentals'; stat2Val = '${safeData['activeRentals'] ?? 0}'; stat2Bg = const Color(0xFFFFFBEB); stat2Color = const Color(0xFFD97706);
      stat3Label = 'Maintenance'; stat3Val = '${safeData['maintenance'] ?? 0}'; stat3Bg = const Color(0xFFFEF2F2); stat3Color = const Color(0xFFDC2626);
    } else if (title == 'Manpower') {
      stat1Label = 'Booked Hours'; stat1Val = '${safeData['bookedHours'] ?? 0}h'; stat1Bg = const Color(0xFFFAF5FF); stat1Color = kPrimaryColor;
      stat2Label = 'Remaining'; stat2Val = '${safeData['remainingHours'] ?? 0}h'; stat2Bg = const Color(0xFFF0FDF4); stat2Color = const Color(0xFF16A34A);
      stat3Label = 'Upcoming'; stat3Val = '${safeData['upcoming'] ?? 0}'; stat3Bg = const Color(0xFFF3F4F6); stat3Color = Colors.grey.shade700;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, color: kPrimaryColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildStatBlock(stat1Val, stat1Label, stat1Bg, stat1Color)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatBlock(stat2Val, stat2Label, stat2Bg, stat2Color)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatBlock(stat3Val, stat3Label, stat3Bg, stat3Color)),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStatBlock(String value, String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: textColor, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }


  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: kPrimaryColor, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodaySchedule() {
    final events = _stats?['todayEvents'] as List<dynamic>? ?? [];
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text('No events scheduled for today.', style: TextStyle(color: Colors.grey))),
            )
          else ...[
            ...events.map((ev) {
              final isBlocked = ev['eventType'] == 'Blocked';
              Color color = Colors.purple;
              if (ev['category'] == 'Equipment') color = Colors.orange;
              else if (ev['category'] == 'Manpower') color = Colors.green;
              
              if (isBlocked) {
                color = Colors.grey.shade600;
              }
              
              String title = ev['title'] ?? 'Booking';
              if (ev['subtitle'] != null) title += ' — ${ev['subtitle']}';
              
              final tag = isBlocked ? 'Blocked' : (ev['category'] ?? 'Event');
              
              return _buildScheduleItem(color, title, ev['time'] ?? '', tag);
            }),
            const Divider(height: 24),
            Text('${events.length} event(s) total today', style: const TextStyle(color: kPrimaryColor, fontWeight: FontWeight.w600, fontSize: 13)),
          ]
        ],
      ),
    );
  }

  Widget _buildScheduleItem(Color dotColor, String title, String time, String tag) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 8, height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(time, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(tag, style: TextStyle(color: dotColor, fontSize: 10, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }
}
