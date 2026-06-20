import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/availability_service.dart';

class CategoryInventoryScreen extends StatefulWidget {
  final String category;

  const CategoryInventoryScreen({super.key, required this.category});

  @override
  State<CategoryInventoryScreen> createState() =>
      _CategoryInventoryScreenState();
}

class _CategoryInventoryScreenState extends State<CategoryInventoryScreen> {
  String _selectedFilter = 'All';

  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchItems();
  }

  Future<void> _fetchItems() async {
    try {
      final realItems =
          await AvailabilityService().getCategoryInventory(widget.category);
      setState(() {
        _items = realItems.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    int totalCount = _items.fold(
        0, (sum, item) => sum + ((item['totalCount'] as int?) ?? 1));
    int availableCount = _items.fold(
        0, (sum, item) => sum + ((item['availableCount'] as int?) ?? 0));
    int rentedCount = _items.fold(
        0, (sum, item) => sum + ((item['rentedCount'] as int?) ?? 0));
    int maintenanceCount = _items.fold(
        0, (sum, item) => sum + ((item['maintenanceCount'] as int?) ?? 0));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => context.pop(),
        ),
        title: Text(
          '${widget.category} Inventory',
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: const Color(0xFFFAF5FF),
                  borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.search, color: kPrimaryColor, size: 18),
            ),
            onPressed: () {},
          ),
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: const Color(0xFFFAF5FF),
                  borderRadius: BorderRadius.circular(8)),
              child:
                  const Icon(Icons.filter_list, color: kPrimaryColor, size: 18),
            ),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$totalCount items in ${widget.category}',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                                child: _buildStatBlock(
                                    totalCount.toString(),
                                    'Total',
                                    const Color(0xFFFAF5FF),
                                    kPrimaryColor)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _buildStatBlock(
                                    availableCount.toString(),
                                    'Available',
                                    const Color(0xFFF0FDF4),
                                    const Color(0xFF16A34A))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _buildStatBlock(
                                    rentedCount.toString(),
                                    'Rented',
                                    const Color(0xFFFFFBEB),
                                    const Color(0xFFD97706))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _buildStatBlock(
                                    maintenanceCount.toString(),
                                    'Maintenance',
                                    const Color(0xFFFEF2F2),
                                    const Color(0xFFDC2626))),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          decoration: InputDecoration(
                            hintText:
                                'Search ${widget.category.toLowerCase()}...',
                            prefixIcon:
                                const Icon(Icons.search, color: Colors.grey),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade200)),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade200)),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 0),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildFilters(),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _items.isEmpty
                        ? Center(
                            child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Text(
                                    'No ${widget.category} listings found.')))
                        : Column(
                            children: _items.map((item) {
                              final title =
                                  item['listing_title'] ?? 'Unknown Item';
                              final initials = title.length > 1
                                  ? title.substring(0, 2).toUpperCase()
                                  : 'NA';
                              final status = item['availabilityStatus'] ?? item['status'] ?? 'Inactive';

                              return _buildInventoryItem(
                                rawItem: item,
                                id: item['id'].toString(),
                                initials: initials,
                                imageUrl: item['image_1'],
                                bgColor: const Color(0xFF1E3A8A),
                                title: title,
                                subtitle: widget.category,
                                status: status,
                                statusBg: status == 'Available'
                                    ? const Color(0xFFF0FDF4)
                                    : const Color(0xFFFEF2F2),
                                statusColor: status == 'Available'
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFFDC2626),
                                availableCount: item['availableCount'] ?? 0,
                                totalCount: item['totalCount'] ?? 0,
                                rentedCount: item['rentedCount'] ?? 0,
                                nextPickup: item['nextPickup'] ?? '',
                                activity: item['activity'] ?? '',
                              );
                            }).toList(),
                          ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          String route = '/create-listing';
          if (widget.category == 'Equipment') {
            route = '/create-equipment';
          } else if (widget.category == 'Manpower') {
            route = '/create-service';
          }
          final res = await context.push(route);
          if (res == true) {
            _fetchItems();
          }
        },
        backgroundColor: kPrimaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildStatBlock(
      String value, String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
          color: bgColor, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10, color: textColor, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final filters = [
      'All',
      'Available',
      'Limited',
      'Fully Booked',
      'Maintenance'
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedFilter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(f,
                  style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600)),
              selected: isSelected,
              onSelected: (val) => setState(() => _selectedFilter = f),
              selectedColor: kPrimaryColor,
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                    color: isSelected ? kPrimaryColor : Colors.grey.shade300),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInventoryItem({
    required Map<String, dynamic> rawItem,
    required String id,
    required String initials,
    String? imageUrl,
    required Color bgColor,
    required String title,
    required String subtitle,
    required String status,
    required Color statusBg,
    required Color statusColor,
    required int availableCount,
    required int totalCount,
    required int rentedCount,
    required String nextPickup,
    required String activity,
  }) {
    double progress = totalCount > 0 ? availableCount / totalCount : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                    color: bgColor, borderRadius: BorderRadius.circular(12)),
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Center(
                                    child: Text(initials,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18)))),
                      )
                    : Center(
                        child: Text(initials,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(status,
                              style: TextStyle(
                                  color: statusColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        )
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$availableCount/$totalCount available',
                            style: const TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w600)),
                        Text('$rentedCount rented',
                            style: const TextStyle(
                                fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey.shade200,
                      color: statusColor,
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Next Pickup',
                          style: TextStyle(fontSize: 10, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(nextPickup,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Activity',
                          style: TextStyle(fontSize: 10, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(activity,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    context.push(
                        '/item-schedule?category=${widget.category}&itemId=$id&itemName=$title&totalCount=$totalCount',
                        extra: rawItem);
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                  child: const Text('View Calendar',
                      style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () async {
                    final cat = (rawItem['category'] ?? '').toString().toLowerCase();
                    String editRoute;
                    if (cat == 'equipment') {
                      editRoute = '/create-equipment';
                    } else if (cat == 'manpower' || cat == 'service') {
                      editRoute = '/create-service';
                    } else {
                      editRoute = '/create-listing';
                    }
                    final result = await context.push(editRoute, extra: rawItem);
                    if (result == true) {
                      _fetchItems();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFAF5FF),
                      foregroundColor: kPrimaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                  child: const Text('Manage', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  onPressed: () {
                    context.push('/block-inventory?category=${widget.category}&initialItemId=$id');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey.shade700,
                    side: BorderSide(color: Colors.grey.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(kRadius)),
                  ),
                  child: const Text('Block', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}
