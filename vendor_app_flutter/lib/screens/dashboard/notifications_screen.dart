import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/auth_service.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  List<Map<String, dynamic>> _allNotifications = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      setState(() {}); 
    });
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = await AuthService().getCurrentUser();
      if (user == null || user['vendorId'] == null) throw Exception("Vendor not logged in");

      final vendorId = user['vendorId'].toString();
      final data = await VendorService().getNotifications(vendorId);
      if (mounted) {
        setState(() {
          _allNotifications = data.cast<Map<String, dynamic>>();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredNotifications {
    if (_tabController.index == 0) return _allNotifications;
    if (_tabController.index == 1) return _allNotifications.where((n) {
      final t = n['type'];
      return t == 'booking' || (t == 'system' && (n['title'] ?? '').toString().contains('Booking'));
    }).toList();
    if (_tabController.index == 2) return _allNotifications.where((n) {
      final t = n['type'];
      return t == 'payment' || t == 'earnings';
    }).toList();
    if (_tabController.index == 3) return _allNotifications.where((n) => n['type'] == 'review').toList();
    return _allNotifications;
  }

  int get _newCount => _allNotifications.where((n) => n['is_read'] != true).length;

  void _markAsRead(String id, String type) {
    // In a full implementation, you would also call an API to mark as read
    setState(() {
      final idx = _allNotifications.indexWhere((n) => n['id'].toString() == id);
      if (idx != -1) {
        _allNotifications[idx]['is_read'] = true;
      }
    });

    if (type == 'booking') {
      context.push('/availability');
    } else if (type == 'review') {
      context.push('/dashboard?tab=4&openReviews=true');
    } else {
      context.push('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextPrimary, size: 20),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: kTextPrimary,
                      ),
                    ),
                  ),
                  if (_newCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE11D48), // Red badge
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$_newCount new',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ── Custom Tab Bar ──
            Container(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: kPrimaryColor,
                unselectedLabelColor: kTextSecondary,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                indicatorColor: kPrimaryColor,
                indicatorWeight: 3,
                dividerColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tabs: const [
                  Tab(text: 'All'),
                  Tab(text: 'Bookings'),
                  Tab(text: 'Payments'),
                  Tab(text: 'Reviews'),
                ],
              ),
            ),

            // ── Notifications List ──
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
                  : _error != null
                      ? Center(child: Text('Error: $_error', style: const TextStyle(color: Colors.red)))
                      : _filteredNotifications.isEmpty
                          ? const Center(child: Text('No notifications', style: TextStyle(color: kTextSecondary)))
                          : RefreshIndicator(
                              onRefresh: _loadNotifications,
                              color: kPrimaryColor,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(20),
                                itemCount: _filteredNotifications.length,
                                separatorBuilder: (context, index) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final notif = _filteredNotifications[index];
                                  return _NotificationCard(
                                    notification: notif,
                                    onTap: () {
                                      String t = notif['type']?.toString() ?? 'system';
                                      if (t == 'earnings') t = 'payment';
                                      if (t == 'system' && (notif['title'] ?? '').toString().contains('Booking')) t = 'booking';
                                      _markAsRead(notif['id'].toString(), t);
                                    },
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final Map<String, dynamic> notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isNew = notification['is_read'] != true;
    final String rawType = notification['type'] ?? 'system';
    
    String type = rawType;
    if (rawType == 'earnings') type = 'payment';
    if (rawType == 'system' && (notification['title'] ?? '').toString().contains('Booking')) type = 'booking';
    
    DateTime? parsedTime;
    if (notification['created_at'] != null) {
      parsedTime = DateTime.tryParse(notification['created_at'].toString());
    }
    final String timeStr = parsedTime != null ? timeago.format(parsedTime) : 'Just now';

    IconData iconData;
    Color iconColor;
    Color iconBg;

    switch (type) {
      case 'booking':
        iconData = Icons.calendar_today_outlined;
        iconColor = kPrimaryColor;
        iconBg = const Color(0xFFFAF5FF);
        break;
      case 'payment':
        iconData = Icons.account_balance_wallet_outlined;
        iconColor = const Color(0xFF059669);
        iconBg = const Color(0xFFD1FAE5);
        break;
      case 'review':
        iconData = Icons.star_rounded;
        iconColor = const Color(0xFFD97706);
        iconBg = const Color(0xFFFEF3C7);
        break;
      case 'system':
      default:
        iconData = Icons.check_circle_outline_rounded;
        iconColor = const Color(0xFF0284C7);
        iconBg = const Color(0xFFE0F2FE);
        break;
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isNew ? const Color(0xFFE9D5FF) : const Color(0xFFF3F4F6),
            width: isNew ? 1.5 : 1.0,
          ),
          boxShadow: isNew
              ? [
                  BoxShadow(
                    color: kPrimaryColor.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconData, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notification['title'] ?? 'Notification',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isNew ? FontWeight.w800 : FontWeight.w700,
                            color: kTextPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timeStr,
                        style: const TextStyle(
                          fontSize: 11,
                          color: kTextSecondary,
                        ),
                      ),
                      if (isNew) ...[
                        const SizedBox(width: 8),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: kPrimaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    notification['body'] ?? notification['desc'] ?? '',
                    style: TextStyle(
                      fontSize: 13,
                      color: isNew ? const Color(0xFF4B5563) : kTextSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
