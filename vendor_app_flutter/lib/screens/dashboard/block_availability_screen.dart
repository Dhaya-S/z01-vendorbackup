import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/availability_service.dart';
import 'package:intl/intl.dart';

class BlockAvailabilityScreen extends StatefulWidget {
  const BlockAvailabilityScreen({super.key});

  @override
  State<BlockAvailabilityScreen> createState() => _BlockAvailabilityScreenState();
}

class _BlockAvailabilityScreenState extends State<BlockAvailabilityScreen> {
  String _selectedCategory = 'Studio';
  final List<String> _selectedDates = [];
  String? _selectedReason;
  bool _isLoading = false;

  final List<String> _reasons = [
    'Maintenance', 'Personal Leave', 'Servicing', 'Closed', 'Other'
  ];

  late final List<DateTime> _mockDates;

  @override
  void initState() {
    super.initState();
    _mockDates = List.generate(30, (i) => DateTime.now().add(Duration(days: i)));
  }

  Future<void> _submit() async {
    if (_selectedDates.isEmpty || _selectedReason == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select dates and a reason')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await AvailabilityService().createBlock({
        'category': _selectedCategory,
        'dates': _selectedDates,
        'reason': _selectedReason,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Availability blocked successfully')));
        context.pop();
      }
    } catch (e) {
      debugPrint('Error blocking availability: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Mockup has a white background for this screen
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Block Availability', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
            Text('Mark dates as unavailable', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('1. SELECT CATEGORY'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildCategoryChip('Studio')),
                const SizedBox(width: 8),
                Expanded(child: _buildCategoryChip('Equipment')),
                const SizedBox(width: 8),
                Expanded(child: _buildCategoryChip('Manpower')),
              ],
            ),

            const SizedBox(height: 32),
            _buildSectionTitle('2. SELECT DATES'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _mockDates.map((d) => _buildDateChip(d)).toList(),
            ),

            const SizedBox(height: 32),
            _buildSectionTitle('3. BLOCK REASON'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _reasons.map((r) => _buildReasonChip(r)).toList(),
            ),

            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF3F4F6), // Grey until fully filled
                  foregroundColor: Colors.grey.shade400,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ).copyWith(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (_selectedDates.isNotEmpty && _selectedReason != null) return kPrimaryColor;
                    return const Color(0xFFF3F4F6);
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (_selectedDates.isNotEmpty && _selectedReason != null) return Colors.white;
                    return Colors.grey.shade400;
                  }),
                ),
                child: _isLoading 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Block Availability', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2));
  }

  Widget _buildCategoryChip(String title) {
    final isSelected = _selectedCategory == title;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = title),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFAF5FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? kPrimaryColor : Colors.grey.shade200),
        ),
        child: Center(
          child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? kPrimaryColor : Colors.black87, fontSize: 13)),
        ),
      ),
    );
  }

  Widget _buildDateChip(DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final isSelected = _selectedDates.contains(dateStr);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedDates.remove(dateStr);
          } else {
            _selectedDates.add(dateStr);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? kPrimaryColor : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? kPrimaryColor : Colors.grey.shade200),
        ),
        child: Text(DateFormat('MMM d').format(date), style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black87, fontSize: 13)),
      ),
    );
  }

  Widget _buildReasonChip(String reason) {
    final isSelected = _selectedReason == reason;
    return GestureDetector(
      onTap: () => setState(() => _selectedReason = reason),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.black : Colors.grey.shade200, width: isSelected ? 2 : 1),
        ),
        child: Text(reason, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 13)),
      ),
    );
  }
}
