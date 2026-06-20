import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/availability_service.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

class ItemScheduleScreen extends StatefulWidget {
  final String category;
  final String itemId;
  final String itemName;
  final String? totalCount;
  final Map<String, dynamic>? listingData;

  const ItemScheduleScreen({
    super.key,
    required this.category,
    required this.itemId,
    required this.itemName,
    this.totalCount,
    this.listingData,
  });

  @override
  State<ItemScheduleScreen> createState() => _ItemScheduleScreenState();
}

class _ItemScheduleScreenState extends State<ItemScheduleScreen> {
  DateTime _selectedDate = DateTime.now();
  List<dynamic> _dayEvents = [];
  bool _isLoading = false;
  
  final int _daysBefore = 15;
  final int _totalDays = 60;
  late final ScrollController _scrollController;
  
  String _selectedTab = 'Inventory';
  Map<String, dynamic> _specs = {};

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    if (widget.listingData != null && widget.listingData!['specifications'] != null) {
      try {
        final specsRaw = widget.listingData!['specifications'];
        if (specsRaw is String) {
          _specs = jsonDecode(specsRaw);
        } else if (specsRaw is Map) {
          _specs = Map<String, dynamic>.from(specsRaw as Map);
        }
      } catch (_) {}
    }
    _fetchSchedule();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToToday();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToToday() {
    if (_scrollController.hasClients) {
      final screenWidth = MediaQuery.of(context).size.width;
      final targetOffset = (_daysBefore * 76.0) - (screenWidth / 2) + 38.0;
      _scrollController.animateTo(
        targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _fetchSchedule() async {
    setState(() => _isLoading = true);
    try {
      final dateIso = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final data = await AvailabilityService().getSchedule(dateIso, widget.category, listingId: widget.itemId);
      
      final allEvents = data['events'] as List<dynamic>? ?? [];
      final itemEvents = allEvents.where((e) => e['type'] == 'Booked' || e['type'] == 'Unavailable').toList();

      setState(() {
        _dayEvents = itemEvents;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = int.tryParse(widget.totalCount ?? '1') ?? 1;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.itemName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
            Text('$totalCount units total', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(12)),
            child: Center(
              child: Text(
                widget.category == 'Equipment' ? 'Camera' : widget.category,
                style: const TextStyle(color: Color(0xFFD97706), fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          )
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.only(top: 100),
                child: CircularProgressIndicator(color: kPrimaryColor),
              ),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBanner(),
                  const SizedBox(height: 24),
                  _buildDateStrip(),
                  const SizedBox(height: 24),
                  _buildTabs(),
                  const SizedBox(height: 24),
                  if (_selectedTab == 'Inventory') ...[
                    _buildDaySummary(),
                    const SizedBox(height: 24),
                    _buildRentalWindow(),
                    const SizedBox(height: 24),
                    _buildLegend(),
                    const SizedBox(height: 24),
                    _buildScheduleList(),
                  ] else ...[
                    _buildSettingsTab(),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton(
            onPressed: () {
              context.push('/block-inventory?category=${widget.category}&initialItemId=${widget.itemId}');
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFE11D48)),
              backgroundColor: const Color(0xFFFFF1F2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Block Inventory', style: TextStyle(color: Color(0xFFE11D48), fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBanner() {
    final totalCount = int.tryParse(widget.totalCount ?? '1') ?? 1;
    final booked = _dayEvents.where((e) => e['type'] == 'Booked').length;
    final blocked = _dayEvents
        .where((e) => e['type'] == 'Unavailable')
        .fold<int>(0, (sum, e) => sum + ((e['units'] as int?) ?? 1));
    final available = (totalCount - booked - blocked).clamp(0, totalCount);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.category == 'Equipment' ? 'Camera' : widget.category, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                child: Text('$available/$totalCount available', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            ],
          ),
          const SizedBox(height: 4),
          Text(widget.itemName, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _buildBannerStat('$available', 'Available')),
              const SizedBox(width: 8),
              Expanded(child: _buildBannerStat('$booked', 'Rented')),
              const SizedBox(width: 8),
              Expanded(child: _buildBannerStat('$blocked', 'Maintenance')),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBannerStat(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildDateStrip() {
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: List.generate(_totalDays, (index) {
          final date = DateTime.now().subtract(Duration(days: _daysBefore)).add(Duration(days: index));
          final isSelected = date.year == _selectedDate.year && date.month == _selectedDate.month && date.day == _selectedDate.day;
          
          return GestureDetector(
            onTap: () {
              setState(() => _selectedDate = date);
              _fetchSchedule();
            },
            child: Container(
              width: 68,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? kPrimaryColor : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isSelected ? kPrimaryColor : Colors.grey.shade200),
                boxShadow: [
                  if (!isSelected) BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 4, offset: const Offset(0, 2))
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(DateFormat('EEE').format(date), style: TextStyle(color: isSelected ? Colors.white70 : Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('${date.day}', style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTab = 'Inventory'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _selectedTab == 'Inventory' ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: _selectedTab == 'Inventory'
                        ? [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            )
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      'Inventory',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _selectedTab == 'Inventory' ? Colors.black : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTab = 'Settings'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _selectedTab == 'Settings' ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: _selectedTab == 'Settings'
                        ? [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            )
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      'Settings',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _selectedTab == 'Settings' ? Colors.black : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab() {
    final pickupStart = _specs['pickupStart'] ?? '10:00 AM';
    final pickupEnd = _specs['pickupEnd'] ?? '11:00 AM';
    final windowDur = _specs['pickupWindowDurations'] != null 
        ? (_specs['pickupWindowDurations'] as List).join(', ') 
        : '1 Hour';
    final prepBuffer = _specs['prepBuffer'] ?? '30 Minutes';

    final minRental = _specs['minRental'] ?? '2 Hours';
    final maxRental = _specs['maxRental'] ?? '8 Hours';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Pickup Window Card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pickup Window',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 16),
              _buildSettingRow('Pickup Start', pickupStart),
              const Divider(height: 24, color: Color(0xFFF1F5F9)),
              _buildSettingRow('Pickup End', pickupEnd),
              const Divider(height: 24, color: Color(0xFFF1F5F9)),
              _buildSettingRow('Window Duration', windowDur),
              const Divider(height: 24, color: Color(0xFFF1F5F9)),
              _buildSettingRow('Preparation Buffer', prepBuffer),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Rental Duration Card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rental Duration',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 16),
              _buildSettingRow('Minimum Rental', minRental),
              const Divider(height: 24, color: Color(0xFFF1F5F9)),
              _buildSettingRow('Maximum Rental', maxRental),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildDaySummary() {
    final totalCount = int.tryParse(widget.totalCount ?? '1') ?? 1;
    final bookedToday = _dayEvents.where((e) => e['type'] == 'Booked').length;
    final blockedToday = _dayEvents
        .where((e) => e['type'] == 'Unavailable')
        .fold<int>(0, (sum, e) => sum + ((e['units'] as int?) ?? 1));
    final availableToday = (totalCount - bookedToday - blockedToday).clamp(0, totalCount);

    String status = 'Available';
    Color statusColor = const Color(0xFF16A34A);
    Color statusBg = const Color(0xFFF0FDF4);
    
    if (availableToday == 0) {
      status = 'Fully Booked';
      statusColor = kPrimaryColor;
      statusBg = const Color(0xFFFAF5FF);
    } else if (bookedToday > 0 || blockedToday > 0) {
      status = 'Limited';
      statusColor = const Color(0xFFD97706);
      statusBg = const Color(0xFFFFFBEB);
    }

    final formattedDate = DateFormat('MMMM d').format(_selectedDate);
    final progress = totalCount > 0 ? availableToday / totalCount : 0.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formattedDate, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                child: Text(status, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.shade200,
                  color: statusColor,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              Text('$availableToday/$totalCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _buildSmallStatBlock('$availableToday', 'Available', const Color(0xFFF0FDF4), const Color(0xFF16A34A))),
              const SizedBox(width: 8),
              Expanded(child: _buildSmallStatBlock('$bookedToday', 'Rented', const Color(0xFFFFFBEB), const Color(0xFFD97706))),
              const SizedBox(width: 8),
              Expanded(child: _buildSmallStatBlock('$blockedToday', 'Maint.', const Color(0xFFFEF2F2), const Color(0xFFDC2626))),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildScheduleList() {
    if (_dayEvents.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: Text('No schedule events for this day.', style: TextStyle(color: Colors.grey))),
      );
    }
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TIMELINE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              children: _dayEvents.map((ev) {
                final isBooked = ev['type'] == 'Booked';
                final color = isBooked ? kPrimaryColor : const Color(0xFFDC2626);
                final subtitle = isBooked ? (ev['subtitle'] ?? 'Customer') : 'Vendor Block';
                
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ev['title'] ?? (isBooked ? 'Booked' : 'Blocked'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 4),
                            Text('$subtitle • ${ev['time'] ?? 'All Day'}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(isBooked ? 'Booked' : 'Blocked', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallStatBlock(String value, String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 10, color: textColor, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildRentalWindow() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Rental Window', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 20),
          _buildWindowItem(Icons.arrow_forward_rounded, const Color(0xFF16A34A), 'Pickup Window', '10:00 AM – 11:00 AM'),
          const Divider(height: 32, color: Color(0xFFF3F4F6)),
          _buildWindowItem(Icons.sync, const Color(0xFF6366F1), 'Max Rental Duration', '8 hours'),
          const Divider(height: 32, color: Color(0xFFF3F4F6)),
          _buildWindowItem(Icons.arrow_back_rounded, const Color(0xFFD97706), 'Latest Return', '7:00 PM'),
        ],
      ),
    );
  }

  Widget _buildWindowItem(IconData icon, Color iconColor, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        )
      ],
    );
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildLegendItem('Available', const Color(0xFF16A34A), const Color(0xFFF0FDF4)),
          _buildLegendItem('Limited', const Color(0xFFD97706), const Color(0xFFFFFBEB)),
          _buildLegendItem('Fully Booked', kPrimaryColor, const Color(0xFFFAF5FF)),
          _buildLegendItem('Maintenance', const Color(0xFFE11D48), const Color(0xFFFFF1F2)),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String text, Color color, Color bg) {
    return Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold));
  }
}
