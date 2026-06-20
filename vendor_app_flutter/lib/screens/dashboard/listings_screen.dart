import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/vendor_service.dart';
import '../../core/constants.dart';
import '../../models/vendor_model.dart';
import 'package:dio/dio.dart';
class ListingsScreen extends StatefulWidget {
  final VendorModel? vendor;
  final VoidCallback? onRefresh;
  const ListingsScreen({super.key, this.vendor, this.onRefresh});

  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends State<ListingsScreen> {
  List<Map<String, dynamic>> _listings = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadListings();
  }

  Future<void> _loadListings() async {
    setState(() => _isLoading = true);
    try {
      final data = await VendorService().getAllProducts();
      final list = data.cast<Map<String, dynamic>>();
      if (mounted) {
        setState(() {
          _listings = list;
          _applyFilters();
        });
      }
    } catch (e) {
      debugPrint('Error loading listings: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _navigateAndRefresh(String path, [dynamic extra]) async {
    final result = await context.push(path, extra: extra);
    if (result == true) {
      if (widget.onRefresh != null) {
        widget.onRefresh!();
      } else {
        _loadListings();
      }
    }
  }

  bool _hasService(String type) {
    if (widget.vendor == null || widget.vendor!.serviceTypes == null || widget.vendor!.serviceTypes!.isEmpty) {
      return true; // default to showing all if no data
    }
    final types = widget.vendor!.serviceTypes!.map((e) => e.toLowerCase()).toList();
    if (type.toLowerCase() == 'manpower' || type.toLowerCase() == 'service') {
      return types.contains('manpower') || types.contains('service');
    }
    return types.contains(type.toLowerCase());
  }

  void _applyFilters([String? query]) {
    if (query != null) _searchQuery = query;
    setState(() {
      _filtered = _listings.where((l) {
        // Category filter
        final cat = (l['category'] ?? '').toString().toLowerCase();
        bool matchesFilter = true;
        if (_selectedFilter == 'Studios') {
          matchesFilter = cat == 'studio';
        } else if (_selectedFilter == 'Equipment') {
          matchesFilter = cat == 'equipment';
        } else if (_selectedFilter == 'Manpower') {
          matchesFilter = cat == 'manpower' || cat == 'service';
        }

        // Search query
        bool matchesSearch = true;
        if (_searchQuery.isNotEmpty) {
          final title = (l['listing_title'] ?? '').toString().toLowerCase();
          matchesSearch = title.contains(_searchQuery.toLowerCase());
        }

        return matchesFilter && matchesSearch;
      }).toList();
    });
  }

  Future<void> _handleDelete(String id, String category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Listing',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
    if (confirmed == true) {
      try {
        await VendorService().deleteProduct(id, category);
        setState(() {
          _listings.removeWhere((l) => l['id'].toString() == id);
          _applyFilters();
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    }
  }

  Future<void> _handleToggleStatus(Map<String, dynamic> listing) async {
    final id = listing['id'].toString();
    final category = listing['category'] ?? 'Studio';
    final currentStatus = (listing['status'] ?? 'draft').toString().toLowerCase();
    final newStatus = currentStatus == 'active' ? 'paused' : 'active';
    
    // Copy all data, just update status. 
    // The backend update uses PUT and requires all fields.
    final payload = Map<String, dynamic>.from(listing);
    payload['status'] = newStatus;
    
    setState(() => _isLoading = true);
    try {
      await VendorService().updateProduct(id, category, payload);
      // Reload listings to reflect changes
      await _loadListings();
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        String errorMessage = e.toString();
        
        // Extract backend error message if it's a DioException
        if (e is DioException && e.response?.data != null) {
          final data = e.response!.data;
          if (data is Map && data['message'] != null) {
            errorMessage = data['message'].toString();
          } else {
            errorMessage = 'Bad response from server (${e.response?.statusCode})';
          }
        }
        
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9FAFB),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF6B21A8))),
      );
    }

    if (_listings.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: _EmptyState(
            showStudio: _hasService('Studios'),
            showEquipment: _hasService('Equipment'),
            showService: _hasService('Manpower'),
            onStudioTap: () => _navigateAndRefresh('/create-listing'),
            onEquipmentTap: () => _navigateAndRefresh('/create-equipment'),
            onServiceTap: () => _navigateAndRefresh('/create-service'),
            onBackTap: () => context.go('/dashboard'),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
            builder: (context) => Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Add Listing', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                  const SizedBox(height: 16),
                  if (_hasService('Studios')) ...[
                    ListTile(
                      leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.dashboard_outlined, color: Color(0xFF6B21A8))),
                      title: const Text('Add Studio', style: TextStyle(fontWeight: FontWeight.bold)),
                      onTap: () { Navigator.pop(context); _navigateAndRefresh('/create-listing'); },
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_hasService('Equipment')) ...[
                    ListTile(
                      leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.camera_alt_outlined, color: Color(0xFF6B21A8))),
                      title: const Text('Add Equipment', style: TextStyle(fontWeight: FontWeight.bold)),
                      onTap: () { Navigator.pop(context); _navigateAndRefresh('/create-equipment'); },
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_hasService('Manpower')) ...[
                    ListTile(
                      leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.people_outline_rounded, color: Color(0xFF6B21A8))),
                      title: const Text('Add Service', style: TextStyle(fontWeight: FontWeight.bold)),
                      onTap: () { Navigator.pop(context); _navigateAndRefresh('/create-service'); },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
        backgroundColor: const Color(0xFF6B21A8), // Deep purple
        elevation: 4,
        icon: const Icon(Icons.add, color: Colors.white, size: 20),
        label: const Text(
          'Add',
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Your Listings',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E1B4B)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3E8FF), // Light purple bg
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_listings.length} total',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6B21A8), // Dark purple text
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Search Bar
                  TextField(
                    onChanged: _applyFilters,
                    decoration: InputDecoration(
                      hintText: 'Search listings...',
                      hintStyle:
                          TextStyle(color: Colors.grey.shade400, fontSize: 14),
                      prefixIcon:
                          const Icon(Icons.search, color: Colors.grey, size: 20),
                      filled: true,
                      fillColor: const Color(0xFFF3F4F6), // Light grey/purple
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Filters
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'All',
                          isSelected: _selectedFilter == 'All',
                          onTap: () {
                            setState(() => _selectedFilter = 'All');
                            _applyFilters();
                          },
                        ),
                        const SizedBox(width: 8),
                        if (_hasService('Studios')) ...[
                          _FilterChip(
                            label: 'Studios',
                            isSelected: _selectedFilter == 'Studios',
                            onTap: () {
                              setState(() => _selectedFilter = 'Studios');
                              _applyFilters();
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (_hasService('Equipment')) ...[
                          _FilterChip(
                            label: 'Equipment',
                            isSelected: _selectedFilter == 'Equipment',
                            onTap: () {
                              setState(() => _selectedFilter = 'Equipment');
                              _applyFilters();
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (_hasService('Manpower'))
                          _FilterChip(
                            label: 'Manpower',
                            isSelected: _selectedFilter == 'Manpower',
                            onTap: () {
                              setState(() => _selectedFilter = 'Manpower');
                              _applyFilters();
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Content
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadListings,
                color: const Color(0xFF6B21A8),
                child: ListView.separated(
                  padding: const EdgeInsets.only(
                      left: 16, right: 16, top: 16, bottom: 80), // bottom padding for FAB
                  itemCount: _filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (ctx, i) {
                    final listing = _filtered[i];
                    return _ListingCard(
                      listing: listing,
                      onView: () => context.push('/view-listing', extra: listing),
                      onEdit: () {
                        final cat = (listing['category'] ?? '').toString().toLowerCase();
                        if (cat == 'equipment') {
                          _navigateAndRefresh('/create-equipment', listing);
                        } else if (cat == 'manpower' || cat == 'service') {
                          _navigateAndRefresh('/create-service', listing);
                        } else {
                          _navigateAndRefresh('/create-listing', listing);
                        }
                      },
                      onToggleStatus: () => _handleToggleStatus(listing),
                      onDelete: () => _handleDelete(
                          listing['id'].toString(),
                          listing['category'] ?? 'Studio'),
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

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6B21A8) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF6B21A8) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF4B5563),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool showStudio;
  final bool showEquipment;
  final bool showService;
  final VoidCallback onStudioTap;
  final VoidCallback onEquipmentTap;
  final VoidCallback onServiceTap;
  final VoidCallback onBackTap;
  
  const _EmptyState({
    required this.showStudio,
    required this.showEquipment,
    required this.showService,
    required this.onStudioTap,
    required this.onEquipmentTap,
    required this.onServiceTap,
    required this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back Button
          GestureDetector(
            onTap: onBackTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF), // Light purple
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, 
                color: Color(0xFF1E1B4B), size: 18),
            ),
          ),
          const SizedBox(height: 24),
          
          const Text(
            'Add a Listing',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E1B4B),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose the type of listing you want to create.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 32),
          
          if (showStudio) ...[
            _ListingTypeCard(
              title: 'Add Studio',
              subtitle: 'List and manage creative studio spaces',
              icon: Icons.dashboard_outlined,
              onTap: onStudioTap,
            ),
            const SizedBox(height: 16),
          ],
          
          if (showEquipment) ...[
            _ListingTypeCard(
              title: 'Add Equipment',
              subtitle: 'List gear for rent by session or day',
              icon: Icons.camera_alt_outlined,
              onTap: onEquipmentTap,
            ),
            const SizedBox(height: 16),
          ],
          
          if (showService) ...[
            _ListingTypeCard(
              title: 'Add Service',
              subtitle: 'Offer photography, video, or creative services',
              icon: Icons.people_outline_rounded,
              onTap: onServiceTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _ListingTypeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ListingTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3F4F6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: const Color(0xFF6B21A8), size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E1B4B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, color: Colors.grey.shade400, size: 20),
          ],
        ),
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  const _ListingCard({
    required this.listing,
    required this.onView,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = listing['image_1'] as String?;
    final title = listing['listing_title'] ?? 'Untitled';
    final category = (listing['category'] ?? 'Studio').toString();
    final isEquipment = category.toLowerCase() == 'equipment';
    final isService = category.toLowerCase() == 'manpower' || category.toLowerCase() == 'service';
    final isStudio = !isEquipment && !isService;

    // Pick the right price field per category
    String priceStr;
    if (isEquipment) {
      priceStr = listing['price_per_day']?.toString() ?? listing['price_per_hour']?.toString() ?? '0';
    } else {
      priceStr = listing['price_per_hour']?.toString() ?? listing['price_per_day']?.toString() ?? '0';
    }
    final bookings = listing['total_bookings']?.toString() ?? '0';
    final status = (listing['status'] ?? 'draft').toString().toLowerCase();

    // Subtitle based on category
    final subCategory = listing['sub_category'] ?? category;

    // Price suffix
    String priceSuffix = '/hr';
    if (isEquipment) priceSuffix = '/day';
    if (isService) priceSuffix = '/event';

    // Status colors
    final bool isActive = status == 'active';
    final statusBg = isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEF9C3);
    final statusColor = isActive ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final statusText = isActive ? 'Active' : 'Draft';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Image Area
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Stack(
              children: [
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _ImagePlaceholder(category: category),
                          errorWidget: (_, __, ___) => _ImagePlaceholder(category: category),
                        )
                      : _ImagePlaceholder(category: category),
                ),
                // Status Badge (Top Left)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ),
                ),
                // Category Badge (Top Right)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      category,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content Details Area
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title & Price
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E1B4B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '₹$priceStr$priceSuffix',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6B21A8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Subtitle & Rating
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      subCategory.toString(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Color(0xFFF59E0B), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          listing['rating']?.toString() ?? '4.8',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1B4B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Bookings
                Text(
                  '$bookings active booking${bookings == '1' ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: onEdit,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFF6B21A8)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Center(
                            child: Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B21A8),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: onToggleStatus,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              isActive ? 'Pause' : 'Activate',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: onView,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Center(
                            child: Text(
                              'Preview',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B21A8),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  final String category;
  const _ImagePlaceholder({required this.category});

  @override
  Widget build(BuildContext context) {
    final cat = category.toLowerCase();
    Color bgColor = const Color(0xFFBFA8D8); // Purple default for studio
    IconData iconData = Icons.web_asset_rounded;

    if (cat == 'equipment') {
      bgColor = const Color(0xFF9FBED2); // Blue grey
      iconData = Icons.camera_alt_outlined;
    } else if (cat == 'manpower' || cat == 'service') {
      bgColor = const Color(0xFF98D1AC); // Light green
      iconData = Icons.people_outline_rounded;
    }

    return Container(
      color: bgColor,
      child: Center(
        child: Icon(
          iconData,
          size: 40,
          color: Colors.white.withOpacity(0.8),
        ),
      ),
    );
  }
}
