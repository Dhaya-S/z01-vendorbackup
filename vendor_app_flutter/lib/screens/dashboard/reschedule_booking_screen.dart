import 'package:flutter/material.dart';
import '../../core/constants.dart';

class RescheduleBookingScreen extends StatefulWidget {
  final Map<String, dynamic> booking;

  const RescheduleBookingScreen({super.key, required this.booking});

  @override
  State<RescheduleBookingScreen> createState() => _RescheduleBookingScreenState();
}

class _RescheduleBookingScreenState extends State<RescheduleBookingScreen> {
  int _selectedDateIndex = 2; // Default to 'Tue 28'
  int _selectedTimeIndex = -1;
  bool _isSuccess = false;

  final List<Map<String, String>> _dates = [
    {'dayStr': 'Sun', 'day': '26'},
    {'dayStr': 'Mon', 'day': '27'},
    {'dayStr': 'Tue', 'day': '28'},
    {'dayStr': 'Wed', 'day': '29'},
    {'dayStr': 'Thu', 'day': '30'},
    {'dayStr': 'Fri', 'day': '31'},
  ];

  final List<Map<String, dynamic>> _timeSlots = [
    {'time': '6 AM', 'status': 'available'},
    {'time': '6:30 AM', 'status': 'available'},
    {'time': '7 AM', 'status': 'available'},
    {'time': '7:30 AM', 'status': 'available'},
    {'time': '8 AM', 'status': 'available'},
    {'time': '8:30 AM', 'status': 'available'},
    {'time': '9 AM', 'status': 'available'},
    {'time': '9:30 AM', 'status': 'available'},
    {'time': '10 AM', 'status': 'booked'},
    {'time': '10:30 AM', 'status': 'booked'},
  ];

  @override
  Widget build(BuildContext context) {
    if (_isSuccess) {
      return _buildSuccessView();
    }

    final title = widget.booking['item_name'] ?? widget.booking['listing_title'] ?? widget.booking['listing_category'] ?? 'Listing';
    final dateStr = widget.booking['date'] ?? (widget.booking['start_date'] != null ? widget.booking['start_date'].toString().split('T')[0] : '');
    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      formattedDate = '${months[d.month - 1]} ${d.day}, ${d.year}';
    } catch (_) {
      formattedDate = 'May 25, 2026';
    }
    final timeStr = widget.booking['start_time'] ?? '';
    final duration = widget.booking['duration'] != null ? '${widget.booking['duration']} hrs' : '';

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
        title: const Text('Reschedule Booking', style: TextStyle(color: kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Schedule
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CURRENT SCHEDULE', style: TextStyle(color: kTextSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                  const SizedBox(height: 12),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kTextPrimary)),
                  const SizedBox(height: 16),
                  _buildDetailRow('Date', formattedDate),
                  const SizedBox(height: 8),
                  _buildDetailRow('Time', timeStr),
                  const SizedBox(height: 8),
                  _buildDetailRow('Duration', duration),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Select New Date
            const Text('Select New Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kTextPrimary)),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_dates.length, (index) {
                  final isSelected = _selectedDateIndex == index;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedDateIndex = index),
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      width: 60,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF7E22CE) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isSelected ? const Color(0xFF7E22CE) : const Color(0xFFF3F4F6)),
                      ),
                      child: Column(
                        children: [
                          Text(_dates[index]['dayStr']!, style: TextStyle(color: isSelected ? Colors.white70 : kTextSecondary, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(_dates[index]['day']!, style: TextStyle(color: isSelected ? Colors.white : kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 32),

            // Select Time Slot
            const Text('Select Time Slot', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kTextPrimary)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 12,
                    children: List.generate(_timeSlots.length, (index) {
                      final slot = _timeSlots[index];
                      final isSelected = _selectedTimeIndex == index;
                      final isAvailable = slot['status'] == 'available';

                      Color bgColor = const Color(0xFFF3F4F6);
                      Color textColor = kTextSecondary;

                      if (isSelected) {
                        bgColor = const Color(0xFF7E22CE);
                        textColor = Colors.white;
                      } else if (isAvailable) {
                        bgColor = const Color(0xFFD1FAE5);
                        textColor = const Color(0xFF059669);
                      } else if (slot['status'] == 'booked') {
                        bgColor = const Color(0xFFFEE2E2);
                        textColor = const Color(0xFFDC2626);
                      }

                      return GestureDetector(
                        onTap: () {
                          if (isAvailable) setState(() => _selectedTimeIndex = index);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(slot['time'], style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _buildLegend(const Color(0xFFD1FAE5), 'Available'),
                      const SizedBox(width: 16),
                      _buildLegend(const Color(0xFFFEE2E2), 'Booked'),
                      const SizedBox(width: 16),
                      _buildLegend(const Color(0xFFFEF3C7), 'Buffer'),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Reason
            const Text('Reason (optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kTextPrimary)),
            const SizedBox(height: 12),
            TextField(
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Reason for rescheduling...',
                hintStyle: const TextStyle(color: kTextSecondary, fontSize: 14),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF3F4F6))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF3F4F6))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF7E22CE))),
              ),
            ),
            const SizedBox(height: 40),

            // Confirm Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedTimeIndex != -1 ? () {
                  setState(() => _isSuccess = true);
                } : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF7E22CE),
                  disabledBackgroundColor: const Color(0xFFD1D5DB),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Confirm Reschedule', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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
        Text(label, style: const TextStyle(color: kTextSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(color: kTextPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildLegend(Color color, String text) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 10, color: kTextSecondary, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildSuccessView() {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Color(0xFFD1FAE5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_outline, color: Color(0xFF10B981), size: 40),
              ),
              const SizedBox(height: 24),
              const Text('Booking Rescheduled', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kTextPrimary)),
              const SizedBox(height: 12),
              const Text(
                'The booking has been updated. The customer will be notified.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kTextSecondary, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context); // Go back to details
                    Navigator.pop(context); // Go back to bookings
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF7E22CE),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('Back to Bookings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
