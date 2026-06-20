import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/availability_service.dart';
import 'package:intl/intl.dart';

class StudioScheduleScreen extends StatefulWidget {
  final String category;
  const StudioScheduleScreen({super.key, required this.category});

  @override
  State<StudioScheduleScreen> createState() => _StudioScheduleScreenState();
}

class _StudioScheduleScreenState extends State<StudioScheduleScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isDayView = true;
  String _selectedTab = 'Schedule'; // 'Schedule' or 'Settings'
  Map<String, dynamic>? _scheduleData;
  bool _isLoading = true;

  final int _daysBefore = 15;
  final int _totalDays = 60;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _loadSchedule();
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

  Future<void> _loadSchedule() async {
    setState(() => _isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final data = await AvailabilityService().getSchedule(dateStr, widget.category);
      if (mounted) {
        setState(() {
          _scheduleData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading schedule: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.category} Schedule', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
            Text('CreatorSpace Studio A', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                _buildViewToggle('Day', _isDayView),
                _buildViewToggle('Month', !_isDayView),
              ],
            ),
          )
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: Column(
              children: [
                _buildDateStrip(),
                const SizedBox(height: 12),
                _buildLegend(),
                const SizedBox(height: 16),
                _buildTabs(),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
                : _buildScheduleList(),
          ),
          _buildBottomAction(),
        ],
      ),
    );
  }

  Widget _buildViewToggle(String text, bool isSelected) {
    return GestureDetector(
      onTap: () => setState(() => _isDayView = text == 'Day'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)] : [],
        ),
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? Colors.black : Colors.grey)),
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
              _loadSchedule();
            },
            child: Container(
              width: 68,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? kPrimaryColor : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: isSelected ? null : Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(DateFormat('EEE').format(date), style: TextStyle(fontSize: 12, color: isSelected ? Colors.white70 : Colors.grey)),
                  const SizedBox(height: 4),
                  Text('${date.day}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black)),
                  if (isSelected)
                    Container(margin: const EdgeInsets.only(top: 4), width: 4, height: 4, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildLegendItem('Available', const Color(0xFF10B981)),
          _buildLegendItem('Booked', kPrimaryColor),
          _buildLegendItem('Buffer', Colors.grey.shade400),
          _buildLegendItem('Unavailable', const Color(0xFFEF4444)),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String text, Color color) {
    return Row(
      children: [
        Container(
          width: 8, height: 8,
          decoration: BoxDecoration(color: Colors.transparent, shape: BoxShape.circle, border: Border.all(color: color, width: 2)),
        ),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Row(
        children: [
          Expanded(child: _buildTab('Schedule')),
          Expanded(child: _buildTab('Settings')),
        ],
      ),
    );
  }

  Widget _buildTab(String title) {
    final isSelected = _selectedTab == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = title),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)] : [],
        ),
        child: Center(
          child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.black : Colors.grey, fontSize: 13)),
        ),
      ),
    );
  }

  Widget _buildScheduleList() {
    final events = _scheduleData?['events'] as List<dynamic>? ?? [];
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final ev = events[index];
        return _buildTimelineItem(ev['startTime'], ev['endTime'], ev['type'], ev['title'], ev['subtitle']);
      },
    );
  }

  Widget _buildTimelineItem(String start, String end, String type, String title, String? subtitle) {
    Color bgColor; Color textColor; Color borderColor = Colors.transparent;
    
    if (type == 'Available') { bgColor = const Color(0xFFD1FAE5); textColor = const Color(0xFF047857); }
    else if (type == 'Booked') { bgColor = const Color(0xFFFAF5FF); textColor = kPrimaryColor; }
    else if (type == 'Unavailable') { bgColor = const Color(0xFFFEE2E2); textColor = const Color(0xFFDC2626); }
    else { bgColor = const Color(0xFFF9FAFB); textColor = Colors.grey.shade600; borderColor = Colors.grey.shade200; } // Buffer

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 65,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(start, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey)),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ]
                    ],
                  ),
                  Text('$start – $end', style: TextStyle(fontSize: 10, color: textColor.withValues(alpha: 0.7))),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => context.push('/block-availability'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFFEF4444),
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFEF4444)),
            ),
          ),
          child: const Text('Block Selected Time', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
