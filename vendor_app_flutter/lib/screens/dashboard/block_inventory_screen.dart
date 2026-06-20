import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/availability_service.dart';

class BlockInventoryScreen extends StatefulWidget {
  final String category;
  final String? initialItemId; // Pre-select if arriving from item schedule

  const BlockInventoryScreen({
    super.key,
    required this.category,
    this.initialItemId,
  });

  @override
  State<BlockInventoryScreen> createState() => _BlockInventoryScreenState();
}

class _BlockInventoryScreenState extends State<BlockInventoryScreen> {
  bool _isLoading = true;
  List<dynamic> _inventory = [];
  String? _selectedItemId;
  int _unitsToBlock = 1;
  int _maxUnitsAvailable = 0;
  List<String> _selectedDates = [];
  String _selectedReason = 'Maintenance';

  final List<String> _reasons = [
    'Maintenance',
    'Repair',
    'Personal Use',
    'Damage',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _fetchInventory();
  }

  Future<void> _fetchInventory() async {
    try {
      final items = await AvailabilityService().getCategoryInventory(widget.category);
      if (mounted) {
        setState(() {
          _inventory = items;
          _isLoading = false;
          
          if (widget.initialItemId != null && _inventory.any((i) => i['id'].toString() == widget.initialItemId)) {
            _selectItem(widget.initialItemId!);
          } else if (_inventory.isNotEmpty) {
            _selectItem(_inventory.first['id'].toString());
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _selectItem(String id) {
    final item = _inventory.firstWhere((i) => i['id'].toString() == id);
    setState(() {
      _selectedItemId = id;
      _maxUnitsAvailable = item['availableCount'] ?? 1;
      _unitsToBlock = 1;
      if (_maxUnitsAvailable < 1) _unitsToBlock = 0; // If fully booked
    });
  }

  void _toggleDate(String dateIso) {
    setState(() {
      if (_selectedDates.contains(dateIso)) {
        _selectedDates.remove(dateIso);
      } else {
        _selectedDates.add(dateIso);
      }
      _selectedDates.sort();
    });
  }

  Future<void> _submitBlock() async {
    if (_selectedItemId == null || _unitsToBlock < 1 || _selectedDates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an item, units, and dates.')),
      );
      return;
    }

    // Call API
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    
    try {
      await AvailabilityService().createBlock({
        'category': widget.category,
        'listing_id': int.parse(_selectedItemId!),
        'units': _unitsToBlock,
        'dates': _selectedDates,
        'reason': _selectedReason,
      });

      if (mounted) {
        Navigator.pop(context); // pop loading
        // Find selected item name
        final itemName = _inventory.firstWhere((i) => i['id'].toString() == _selectedItemId)['listing_title'] ?? 'Item';
        
        // Pass info to success screen
        context.pushReplacement('/block-success', extra: {
          'itemName': itemName,
          'units': _unitsToBlock,
          'dates': _selectedDates,
          'reason': _selectedReason,
        });
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // pop loading
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
            const Text('Block Inventory', style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Temporarily remove units from bookings', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ],
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('1. SELECT EQUIPMENT'),
                      const SizedBox(height: 12),
                      _buildEquipmentList(),
                      const SizedBox(height: 24),
                      
                      _buildSectionTitle('2. UNITS TO BLOCK'),
                      const SizedBox(height: 12),
                      _buildUnitsSelector(),
                      const SizedBox(height: 24),

                      _buildSectionTitle('3. SELECT DATES'),
                      const SizedBox(height: 12),
                      _buildDateSelector(),
                      const SizedBox(height: 24),

                      _buildSectionTitle('4. BLOCK REASON'),
                      const SizedBox(height: 12),
                      _buildReasonSelector(),
                      const SizedBox(height: 32),
                      
                      _buildSummary(),
                    ],
                  ),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54, letterSpacing: 0.5),
    );
  }

  Widget _buildEquipmentList() {
    final displayList = widget.initialItemId != null
        ? _inventory.where((item) => item['id'].toString() == widget.initialItemId).toList()
        : _inventory;

    return Column(
      children: displayList.map((item) {
        final isSelected = _selectedItemId == item['id'].toString();
        final availableCount = item['availableCount'] ?? 0;
        final totalCount = item['totalCount'] ?? 1;
        final status = item['status'] ?? 'Inactive';
        final title = item['listing_title'] ?? 'Unknown';
        final initials = title.length > 1 ? title.substring(0, 2).toUpperCase() : 'NA';
        final imageUrl = item['image_1'];

        return GestureDetector(
          onTap: widget.initialItemId != null ? null : () => _selectItem(item['id'].toString()), // lock selection
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? const Color(0xFF6B21A8) : Colors.grey.shade200,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: imageUrl != null && imageUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (_,__,___) => Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
                      )
                    : Center(child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text('$availableCount/$totalCount available', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: status == 'Available' ? const Color(0xFFF0FDF4) : (status == 'Limited' ? const Color(0xFFFEF3C7) : const Color(0xFFFEF2F2)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(status, style: TextStyle(
                    fontSize: 10, 
                    fontWeight: FontWeight.bold,
                    color: status == 'Available' ? const Color(0xFF16A34A) : (status == 'Limited' ? const Color(0xFFD97706) : const Color(0xFFDC2626))
                  )),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle, color: Color(0xFF6B21A8), size: 20),
                ]
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildUnitsSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Block $_unitsToBlock of $_maxUnitsAvailable units', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 4),
              Text('$_maxUnitsAvailable currently available', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove, size: 20),
                  onPressed: _unitsToBlock > 1 ? () => setState(() => _unitsToBlock--) : null,
                  color: _unitsToBlock > 1 ? Colors.black : Colors.grey,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  padding: EdgeInsets.zero,
                ),
                Text('$_unitsToBlock', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                IconButton(
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: _unitsToBlock < _maxUnitsAvailable ? () => setState(() => _unitsToBlock++) : null,
                  color: _unitsToBlock < _maxUnitsAvailable ? Colors.black : Colors.grey,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    // Generate next 30 days
    final now = DateTime.now();
    final dates = List.generate(30, (i) => now.add(Duration(days: i)));
    
    final weekdayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 95,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: dates.length,
              itemBuilder: (context, index) {
                final d = dates[index];
                final dateIso = d.toIso8601String().split('T')[0];
                final isSelected = _selectedDates.contains(dateIso);
                final dayName = weekdayNames[d.weekday % 7];
                final dayNumber = d.day.toString();
                final monthName = monthNames[d.month - 1];

                return Padding(
                  padding: const EdgeInsets.only(right: 10.0),
                  child: GestureDetector(
                    onTap: () => _toggleDate(dateIso),
                    child: Container(
                      width: 65,
                      decoration: BoxDecoration(
                        color: isSelected ? kPrimaryColor : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? kPrimaryColor : const Color(0xFFE5E7EB),
                          width: 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: kPrimaryColor.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                )
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white70 : kTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dayNumber,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : kTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            monthName,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.white70 : kTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_selectedDates.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: kPrimaryLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kPrimaryBorder),
              ),
              child: Text(
                '${_selectedDates.length} dates selected',
                style: const TextStyle(
                  color: kPrimaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          ]
        ],
      ),
    );
  }

  Widget _buildReasonSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _reasons.map((r) {
        final isSelected = _selectedReason == r;
        return ChoiceChip(
          label: Text(r),
          selected: isSelected,
          onSelected: (val) => setState(() => _selectedReason = r),
          selectedColor: const Color(0xFF6B21A8),
          backgroundColor: Colors.white,
          labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: isSelected ? const Color(0xFF6B21A8) : Colors.grey.shade300),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSummary() {
    if (_selectedItemId == null || _selectedDates.isEmpty) return const SizedBox.shrink();

    final item = _inventory.firstWhere((i) => i['id'].toString() == _selectedItemId);
    final itemName = item['listing_title'];
    
    // format dates briefly
    String datesStr = _selectedDates.map((d) {
      final dt = DateTime.parse(d);
      final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${monthNames[dt.month - 1]} ${dt.day}';
    }).join(', ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Block Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.black87, fontSize: 13, height: 1.5),
              children: [
                TextSpan(text: '$_unitsToBlock unit${_unitsToBlock > 1 ? 's' : ''} ', style: const TextStyle(fontWeight: FontWeight.bold)),
                const TextSpan(text: 'of '),
                TextSpan(text: '$itemName ', style: const TextStyle(fontWeight: FontWeight.bold)),
                const TextSpan(text: 'blocked for '),
                TextSpan(text: '$datesStr ', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFDB2777))),
                TextSpan(text: '\n— $_selectedReason.', style: const TextStyle(color: Colors.grey)),
              ]
            )
          )
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16).copyWith(bottom: MediaQuery.of(context).padding.bottom + 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _submitBlock,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626), // Red color from UI
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: const Text('Block Inventory', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
