import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';

class CancelBookingScreen extends StatefulWidget {
  final Map<String, dynamic> booking;

  const CancelBookingScreen({super.key, required this.booking});

  @override
  State<CancelBookingScreen> createState() => _CancelBookingScreenState();
}

class _CancelBookingScreenState extends State<CancelBookingScreen> {
  int? _selectedReason;
  bool _isCancelling = false;

  final List<String> _reasons = [
    'Unavailable on that day',
    'Emergency or unforeseen event',
    'Scheduling conflict',
    'Customer request',
    'Other',
  ];

  Future<void> _showCancelConfirmation(double depositVal) async {
    final bool hasDeposit = depositVal > 0;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Cancel this booking?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kTextPrimary)),
            const SizedBox(height: 12),
            Text(
              hasDeposit
                ? 'This action cannot be undone. The customer will be notified immediately and the ₹${depositVal.toStringAsFixed(0)} security deposit will be refunded to their bank account.'
                : 'This action cannot be undone. The customer will be notified immediately.',
              style: const TextStyle(fontSize: 14, color: kTextSecondary, height: 1.4),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Yes, Cancel Booking', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Keep Booking', style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    // Call the API to update status in database
    setState(() => _isCancelling = true);
    try {
      final bookingId = widget.booking['id']?.toString() ?? '';
      await VendorService().updateBookingStatus(bookingId, 'cancelled');
      if (!mounted) return;
      // Pop all the way back (details + this screen), signal refresh
      Navigator.pop(context); // cancel screen
      Navigator.pop(context, true); // details screen → signals caller to refresh
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to cancel booking. Please try again.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.booking['item_name'] ?? widget.booking['listing_title'] ?? widget.booking['listing_category'] ?? 'Listing';
    final category = widget.booking['listing_category']?.toString() ?? 'Studio';
    
    final dateStr = widget.booking['date'] ?? (widget.booking['start_date'] != null ? widget.booking['start_date'].toString().split('T')[0] : '');
    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      formattedDate = '${months[d.month - 1]} ${d.day}, ${d.year}';
    } catch (_) {
      formattedDate = 'May 15, 2026';
    }
    
    final timeStr = widget.booking['start_time'] ?? '';
    final usersObj = widget.booking['users'];
    final customerName = (usersObj is Map ? usersObj['name'] : null)
        ?? widget.booking['customer_name']
        ?? 'Customer';

    // Deposit amount from booking
    final double depositVal = double.tryParse(
            widget.booking['deposit_amount']?.toString() ?? '0') ?? 0;
    final bool hasDeposit = depositVal > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Color(0xFFF9FAFB), shape: BoxShape.circle),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextPrimary, size: 16),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Cancel Booking', style: TextStyle(color: kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Deposit refund warning banner ──────────────────────────────
            if (hasDeposit) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: Color(0xFFD97706), size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Security Deposit Will Be Refunded',
                            style: TextStyle(
                                color: Color(0xFF92400E),
                                fontSize: 13,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${depositVal.toStringAsFixed(0)} will be automatically refunded to the user\'s bank account within 3–5 business days.',
                            style: const TextStyle(
                                color: Color(0xFFB45309),
                                fontSize: 12,
                                height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Details Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kTextPrimary)),
                  const SizedBox(height: 16),
                  _buildDetailRow('Customer', customerName),
                  const SizedBox(height: 8),
                  _buildDetailRow('Date', formattedDate),
                  const SizedBox(height: 8),
                  _buildDetailRow('Time', timeStr),
                  const SizedBox(height: 8),
                  _buildDetailRow('Category', category),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Reason for Cancellation
            const Text('Reason for Cancellation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kTextPrimary)),
            const SizedBox(height: 16),
            Column(
              children: List.generate(_reasons.length, (index) {
                final isSelected = _selectedReason == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedReason = index),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFFAF5FF) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isSelected ? const Color(0xFF7E22CE) : const Color(0xFFF3F4F6)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: isSelected ? const Color(0xFF7E22CE) : const Color(0xFFD1D5DB), width: isSelected ? 6 : 1.5),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(_reasons[index], style: TextStyle(color: isSelected ? const Color(0xFF7E22CE) : kTextPrimary, fontSize: 14, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500)),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),

            // Cancellation Policy
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cancellation Policy', style: TextStyle(color: Color(0xFFB45309), fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    'Cancellations within 24 hours of the booking start time may incur a 20% penalty. The customer will receive a refund as per platform policy.',
                    style: TextStyle(color: const Color(0xFFB45309).withValues(alpha: 0.8), fontSize: 12, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Confirm Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_selectedReason != null && !_isCancelling) ? () => _showCancelConfirmation(depositVal) : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFFDC2626),
                  disabledBackgroundColor: const Color(0xFFE5E7EB),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  foregroundColor: Colors.white,
                ),
                child: _isCancelling
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : const Text('Confirm Cancellation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)), // Lighter grey for label
        Text(value, style: const TextStyle(color: kTextPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
