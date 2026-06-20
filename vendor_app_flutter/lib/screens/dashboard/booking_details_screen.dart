import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import 'cancel_booking_screen.dart';
import 'confirm_delivery_screen.dart';

class BookingDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> booking;

  const BookingDetailsScreen({super.key, required this.booking});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  bool _isCompleted = false;
  bool _isConfirming = false;

  @override
  Widget build(BuildContext context) {
    final title = widget.booking['item_name'] ??
        widget.booking['listing_title'] ??
        widget.booking['listing_category'] ??
        'Listing';
    final category = widget.booking['listing_category']?.toString() ?? 'Studio';
    final isStudio = category.toLowerCase() == 'studio';
    final isEquipment = category.toLowerCase() == 'equipment';

    final Color leftColor = isStudio
        ? const Color(0xFFC4B5FD)
        : isEquipment
            ? const Color(0xFF93C5FD)
            : const Color(0xFF6EE7B7);
    final String tagText =
        isStudio ? 'Studio' : isEquipment ? 'Equipment' : 'Service';
    final Color tagColor = isStudio
        ? const Color(0xFFA855F7)
        : isEquipment
            ? const Color(0xFF3B82F6)
            : const Color(0xFF10B981);
    final Color tagBg = isStudio
        ? const Color(0xFFFAF5FF)
        : isEquipment
            ? const Color(0xFFEFF6FF)
            : const Color(0xFFECFDF5);

    final String dateStr = widget.booking['date'] ??
        (widget.booking['start_date'] != null
            ? widget.booking['start_date'].toString().split('T')[0]
            : 'Today');

    // Formatting date
    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      formattedDate = '${months[d.month - 1]} ${d.day}, ${d.year}';
    } catch (_) {}

    final String timeStr = widget.booking['start_time'] ?? '00:00';
    final String duration = widget.booking['duration'] != null
        ? '${widget.booking['duration']} hrs'
        : '';
    final double amountVal = double.tryParse(
            (widget.booking['total_price'] ?? widget.booking['total_amount'])
                ?.toString() ??
                '0') ??
        0;
    final String amount = amountVal > 0 ? '₹${amountVal.toStringAsFixed(0)}' : '';

    // ── Deposit ──────────────────────────────────────────────────────────────
    final double depositVal = double.tryParse(
            widget.booking['deposit_amount']?.toString() ?? '0') ??
        0;
    final bool hasDeposit = depositVal > 0;
    final String depositStatusRaw =
        widget.booking['deposit_status']?.toString() ?? 'held';

    final usersObj = widget.booking['users'];
    final String customerName =
        (usersObj is Map ? usersObj['name'] : null) ??
            widget.booking['customer_name'] ??
            'Customer';
    final String customerPhone =
        (usersObj is Map ? usersObj['phone'] : null) ??
            widget.booking['customer_phone'] ??
            '';
    final String customerNote = widget.booking['customer_note'] ?? '';

    final String bookingId = widget.booking['id']?.toString() ?? 'B1';
    final String displayId = bookingId.length > 6
        ? bookingId.substring(0, 6).toUpperCase()
        : bookingId.toUpperCase();

    final String statusRaw =
        widget.booking['status']?.toString().toLowerCase() ?? 'pending';
    String status = 'Upcoming';
    Color statusBg = const Color(0xFFFEF3C7);
    Color statusFg = const Color(0xFFD97706);

    // Payment status deduction
    String paymentText = 'Payment confirmed';
    Color paymentBg = const Color(0xFFECFDF5);
    Color paymentFg = const Color(0xFF059669);
    Color paymentDot = const Color(0xFF10B981);

    if (statusRaw == 'cancelled' || statusRaw == 'rejected') {
      paymentText = 'Payment refunded';
      paymentBg = const Color(0xFFFEF2F2);
      paymentFg = const Color(0xFFDC2626);
      paymentDot = const Color(0xFFEF4444);
    } else if (statusRaw == 'pending') {
      paymentText = 'Payment authorized';
      paymentBg = const Color(0xFFFFFBEB);
      paymentFg = const Color(0xFFD97706);
      paymentDot = const Color(0xFFF59E0B);
    }

    if (statusRaw == 'cancelled') {
      status = 'Completed';
      statusBg = const Color(0xFFE0E7FF);
      statusFg = const Color(0xFF4338CA);
    } else if (statusRaw == 'confirmed' || statusRaw == 'ongoing') {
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

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
                color: Color(0xFFF9FAFB), shape: BoxShape.circle),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: kTextPrimary, size: 16),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Booking Details',
            style: TextStyle(
                color: kTextPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20)),
              child: Text(status,
                  style: TextStyle(
                      color: statusFg,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isCompleted) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.check_circle_outline, color: Color(0xFF10B981)),
                    SizedBox(width: 12),
                    Text('Booking marked as completed',
                        style: TextStyle(
                            color: Color(0xFF059669),
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ],
                ),
              ),
            ],

            // ── Deposit refund notice (cancelled bookings) ──────────────────
            if ((statusRaw == 'cancelled' || statusRaw == 'canceled') &&
                hasDeposit) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline,
                        color: Color(0xFF3B82F6), size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '₹${depositVal.toStringAsFixed(0)} security deposit has been refunded to the user\'s bank account.',
                        style: const TextStyle(
                            color: Color(0xFF1D4ED8),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Header with ID and Tag
            Row(
              children: [
                Text('#$displayId',
                    style: const TextStyle(
                        color: kTextSecondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: tagBg, borderRadius: BorderRadius.circular(8)),
                  child: Text(tagText,
                      style: TextStyle(
                          color: tagColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Booking Details Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: leftColor,
                      borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20)),
                      image: widget.booking['image_1'] != null &&
                              widget.booking['image_1'].toString().isNotEmpty
                          ? DecorationImage(
                              image:
                                  NetworkImage(widget.booking['image_1']),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: widget.booking['image_1'] == null ||
                            widget.booking['image_1'].toString().isEmpty
                        ? const Icon(Icons.image_not_supported,
                            color: Colors.white54, size: 40)
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: kTextPrimary)),
                        const SizedBox(height: 20),
                        _buildDetailRow('Date', formattedDate),
                        const SizedBox(height: 16),
                        _buildDetailRow('Time', timeStr),
                        const SizedBox(height: 16),
                        _buildDetailRow('Duration', duration),
                        const SizedBox(height: 16),
                        _buildDetailRow('Amount', amount, isBold: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Customer Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Customer',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: kTextPrimary)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFF7E22CE),
                        child: Text(
                          customerName.isNotEmpty
                              ? customerName[0].toUpperCase()
                              : 'C',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(customerName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: kTextPrimary)),
                          const SizedBox(height: 2),
                          Text(customerPhone,
                              style: const TextStyle(
                                  fontSize: 12, color: kTextSecondary)),
                        ],
                      ),
                    ],
                  ),
                  if (customerNote.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(
                                text: 'Note: ',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: kTextPrimary,
                                    fontSize: 12)),
                            TextSpan(
                                text: customerNote,
                                style: const TextStyle(
                                    color: kTextSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ]
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Payment Card ──────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payment',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: kTextPrimary)),
                  const SizedBox(height: 16),

                  // Booking amount
                  _buildDetailRow(
                    'Booking amount',
                    amountVal > 0 ? '₹${amountVal.toStringAsFixed(0)}' : '—',
                  ),

                  // Security Deposit row (only if deposit exists)
                  if (hasDeposit) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text('Security deposit',
                                style: TextStyle(
                                    color: kTextSecondary, fontSize: 13)),
                            const SizedBox(width: 8),
                            _buildDepositStatusBadge(depositStatusRaw),
                          ],
                        ),
                        Text(
                          '₹${depositVal.toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: kTextPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],

                  // Platform fee is 10% of the security deposit
                  if (hasDeposit) ...[
                    const SizedBox(height: 12),
                    _buildDetailRow(
                      'Platform fee (10% of deposit)',
                      '₹${(depositVal * 0.10).toStringAsFixed(0)}',
                    ),
                  ],

                  // Divider
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFF3F4F6)),
                  const SizedBox(height: 16),

                  // Total payout = booking amount + deposit (if released to vendor)
                  _buildDetailRow(
                    'Total payout',
                    hasDeposit && depositStatusRaw == 'released_to_vendor'
                        ? '₹${(amountVal + depositVal).toStringAsFixed(0)}'
                        : '₹${amountVal.toStringAsFixed(0)}',
                    isBold: true,
                    valueColor: const Color(0xFF7E22CE),
                  ),

                  const SizedBox(height: 16),

                  // Payment status indicator
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: paymentBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                              color: paymentDot, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Text(paymentText,
                            style: TextStyle(
                                color: paymentFg,
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                      ],
                    ),
                  ),

                  // Deposit info banner
                  if (hasDeposit) ...[
                    const SizedBox(height: 12),
                    _buildDepositInfoBanner(depositStatusRaw, depositVal),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Policies & Rules
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: ExpansionTile(
                title: const Text('Policies & Rules',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: kTextPrimary)),
                iconColor: kTextPrimary,
                collapsedIconColor: kTextPrimary,
                shape: const Border(),
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 20, right: 20, bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildBulletPoint(
                            'Cancellation within 24 hrs incurs a 20% penalty.'),
                        const SizedBox(height: 8),
                        _buildBulletPoint(
                            'Equipment must be returned in original condition.'),
                        const SizedBox(height: 8),
                        _buildBulletPoint(
                            'Studio space must be vacated by session end time.'),
                        if (hasDeposit) ...[
                          const SizedBox(height: 8),
                          _buildBulletPoint(
                              'Security deposit is fully refunded to the user upon cancellation.'),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── Actions ──────────────────────────────────────────────────────
            if (status == 'Ongoing' && !_isCompleted && statusRaw != 'delivered') ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final delivered = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ConfirmDeliveryScreen(booking: widget.booking),
                      ),
                    );
                    if (delivered == true && mounted) {
                      Navigator.pop(context, true); // Go back and trigger refresh
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF7E22CE),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('Confirm Handover / Delivery',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                ),
              ),
            ] else if (statusRaw == 'delivered') ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.hourglass_top_rounded, color: Color(0xFF3B82F6)),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text('Waiting for customer to accept delivery.',
                          style: TextStyle(
                              color: Color(0xFF1D4ED8),
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                    ),
                  ],
                ),
              ),
            ] else if (statusRaw == 'pending' ||
                statusRaw == 'upcoming' ||
                statusRaw == 'not_accepted') ...[
              // Confirm button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isConfirming
                      ? null
                      : () async {
                          // Build confirm dialog text mentioning deposit
                          final depositNote = hasDeposit
                              ? '\n\nConfirming will release the ₹${depositVal.toStringAsFixed(0)} security deposit to your earnings.'
                              : '';

                          final bool? confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Confirm Booking',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: kTextPrimary)),
                              content: Text(
                                'Are you sure you want to confirm this booking?$depositNote',
                                style: const TextStyle(height: 1.5),
                              ),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel',
                                      style:
                                          TextStyle(color: kTextSecondary)),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        const Color(0xFF10B981),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(8)),
                                    elevation: 0,
                                  ),
                                  child: const Text('Yes, Confirm',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          );

                          if (confirm != true) return;

                          setState(() => _isConfirming = true);
                          try {
                            await VendorService().updateBookingStatus(
                              widget.booking['id'].toString(),
                              'confirmed',
                            );
                            if (mounted) {
                              Navigator.pop(context, true);
                            }
                          } catch (e) {
                            setState(() => _isConfirming = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('An error occurred')),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF10B981),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isConfirming
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Confirm Booking',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),

              // Cancel button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final cancelled = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              CancelBookingScreen(booking: widget.booking)),
                    );
                    if (cancelled == true && mounted) {
                      Navigator.pop(context, true);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Color(0xFFEF4444)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Cancel Booking',
                      style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ── Deposit status badge ──────────────────────────────────────────────────
  Widget _buildDepositStatusBadge(String depositStatus) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (depositStatus) {
      case 'released_to_vendor':
        bg = const Color(0xFFD1FAE5);
        fg = const Color(0xFF059669);
        label = 'In Earnings';
        icon = Icons.trending_up_rounded;
        break;
      case 'refunded_to_user':
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF3B82F6);
        label = 'Refunded';
        icon = Icons.undo_rounded;
        break;
      default: // 'held'
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        label = 'Held';
        icon = Icons.lock_outline_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: fg),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // ── Deposit info banner ───────────────────────────────────────────────────
  Widget _buildDepositInfoBanner(String depositStatus, double depositVal) {
    if (depositStatus == 'released_to_vendor') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFD1FAE5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.account_balance_wallet_outlined,
                color: Color(0xFF059669), size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '₹${depositVal.toStringAsFixed(0)} security deposit added to your earnings.',
                style: const TextStyle(
                    color: Color(0xFF059669),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.3),
              ),
            ),
          ],
        ),
      );
    } else if (depositStatus == 'refunded_to_user') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.undo_rounded,
                color: Color(0xFF3B82F6), size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '₹${depositVal.toStringAsFixed(0)} deposit has been refunded to the user\'s bank account.',
                style: const TextStyle(
                    color: Color(0xFF1D4ED8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.3),
              ),
            ),
          ],
        ),
      );
    } else {
      // held
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline_rounded,
                color: Color(0xFFD97706), size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '₹${depositVal.toStringAsFixed(0)} deposit is held. It will be released to your earnings once you confirm the booking.',
                style: const TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.3),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildDetailRow(String label, String value,
      {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: kTextSecondary, fontSize: 13)),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? kTextPrimary,
            fontSize: 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBulletPoint(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 4,
          height: 4,
          decoration: const BoxDecoration(
              color: Color(0xFF7E22CE), shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style:
                  const TextStyle(color: kTextSecondary, fontSize: 12)),
        ),
      ],
    );
  }
}
