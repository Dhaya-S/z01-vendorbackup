import 'package:flutter/material.dart';
import '../../core/constants.dart';

/// Notification Settings Screen.
/// Toggle notifications for bookings, payouts, reviews, promotions.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _pushEnabled = true;
  bool _bookingNew = true;
  bool _bookingCancel = true;
  bool _bookingReminder = true;
  bool _payoutReceived = true;
  bool _payoutFailed = false;
  bool _newReview = true;
  bool _ratingUpdate = false;
  bool _promotions = false;
  bool _newsletter = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      body: Column(
        children: [
          _buildAppBar(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                // Master toggle
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kPrimaryLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kPrimaryBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kPrimaryColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.notifications_active_rounded,
                            color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Push Notifications',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: kTextPrimary)),
                            SizedBox(height: 1),
                            Text('Receive alerts on your device',
                                style: TextStyle(
                                    fontSize: 11, color: kTextSecondary)),
                          ],
                        ),
                      ),
                      Switch(
                        value: _pushEnabled,
                        onChanged: (v) => setState(() => _pushEnabled = v),
                        activeTrackColor: kPrimaryColor,
                        inactiveTrackColor: const Color(0xFFE5E7EB),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Bookings ──
                _sectionLabel('BOOKINGS'),
                const SizedBox(height: 10),
                _toggleRow('New Booking', 'Alert when a booking is placed',
                    _bookingNew, (v) => setState(() => _bookingNew = v)),
                _toggleRow(
                    'Cancellation',
                    'Alert when a booking is cancelled',
                    _bookingCancel,
                    (v) => setState(() => _bookingCancel = v)),
                _toggleRow(
                    'Booking Reminders',
                    'Reminders before upcoming bookings',
                    _bookingReminder,
                    (v) => setState(() => _bookingReminder = v)),

                const SizedBox(height: 24),

                // ── Payouts ──
                _sectionLabel('PAYOUTS'),
                const SizedBox(height: 10),
                _toggleRow(
                    'Payout Received',
                    'When money hits your account',
                    _payoutReceived,
                    (v) => setState(() => _payoutReceived = v)),
                _toggleRow(
                    'Payout Failed',
                    'Alert on failed transactions',
                    _payoutFailed,
                    (v) => setState(() => _payoutFailed = v)),

                const SizedBox(height: 24),

                // ── Reviews ──
                _sectionLabel('REVIEWS'),
                const SizedBox(height: 10),
                _toggleRow('New Review', 'When a customer leaves a review',
                    _newReview, (v) => setState(() => _newReview = v)),
                _toggleRow(
                    'Rating Updates',
                    'When your rating changes',
                    _ratingUpdate,
                    (v) => setState(() => _ratingUpdate = v)),

                const SizedBox(height: 24),

                // ── Marketing ──
                _sectionLabel('MARKETING'),
                const SizedBox(height: 10),
                _toggleRow(
                    'Promotions',
                    'Special offers and deals',
                    _promotions,
                    (v) => setState(() => _promotions = v)),
                _toggleRow(
                    'Newsletter',
                    'Tips and platform updates',
                    _newsletter,
                    (v) => setState(() => _newsletter = v)),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: kBgColor,
          border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kSurfaceColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 16, color: kTextPrimary),
              ),
            ),
            const SizedBox(width: 12),
            const Text('Notification Settings',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: kTextPrimary)),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(text,
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: kTextSecondary,
            letterSpacing: 1.0));
  }

  Widget _toggleRow(String title, String subtitle, bool value,
      ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: kTextPrimary)),
                const SizedBox(height: 1),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 11, color: kTextSecondary)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: _pushEnabled ? onChanged : null,
            activeTrackColor: kPrimaryColor,
            inactiveTrackColor: const Color(0xFFE5E7EB),
          ),
        ],
      ),
    );
  }
}
