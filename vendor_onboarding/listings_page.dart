import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class ListingsPage extends StatefulWidget {
  const ListingsPage({super.key});

  @override
  State<ListingsPage> createState() => _ListingsPageState();
}

class _ListingsPageState extends State<ListingsPage> {
  final supabase = Supabase.instance.client;
  bool _showCreateForm = false;
  Map<String, dynamic>? _editingListing;
  Map<String, dynamic>? _viewingListing;

  // Pagination and Stream state
  int _pageSize = 20;
  bool _hasMore = true;
  String? _vendorId;
  bool _isVendorLoading = true;
  Stream<List<Map<String, dynamic>>>? _listingsStream;

  @override
  void initState() {
    super.initState();
    _loadVendorId();
  }

  Future<void> _loadVendorId() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final vendor = await supabase
        .from('vendors')
        .select('id')
        .eq('user_id', user.id)
        .maybeSingle();

    if (vendor != null && mounted) {
      setState(() {
        _vendorId = vendor['id'];
        _listingsStream = supabase
            .from('vendor_listings')
            .stream(primaryKey: ['id'])
            .eq('vendor_id', _vendorId!)
            .order('created_at');
        _isVendorLoading = false;
      });
    } else if (mounted) {
      setState(() => _isVendorLoading = false);
    }
  }

  Future<void> _deleteListing(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Listing?"),
        content: const Text("This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await supabase.from('vendor_listings').delete().eq('id', id);
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text("Listing deleted successfully"), backgroundColor: Colors.green),
           );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error deleting: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showCreateForm || _editingListing != null) {
      return _CreateListingForm(
        vendorId: _vendorId,
        editingData: _editingListing,
        onCancel: () => setState(() {
          _showCreateForm = false;
          _editingListing = null;
        }),
        onSaved: () {
          setState(() {
            _showCreateForm = false;
            _editingListing = null;
          });
        },
      );
    }

    if (_viewingListing != null) {
      return _ViewListingDetail(
        listing: _viewingListing!,
        onBack: () => setState(() => _viewingListing = null),
      );
    }

    if (_vendorId == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF673AB7)),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Listings", 
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text("Manage your studio and equipment listings",
                    style: TextStyle(fontSize: 14, color: Color(0xFF9E9E9E))),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => setState(() => _showCreateForm = true),
                icon: const Icon(Icons.add, size: 18),
                label: const Text("Create Listing"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF673AB7),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _listingsStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                print("Stream Error: ${snapshot.error}");
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFF673AB7)));
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return _buildEmptyState();
              }

              final listings = snapshot.data!;
              return _buildListingsGrid(listings);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(48),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF5F5F5)),
        ),
        child: Column(
          children: [
            const Icon(Icons.inventory_2, size: 64, color: Color(0xFFE0E0E0)),
            const SizedBox(height: 16),
            const Text("No listings yet", 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text("Create your first listing to start getting bookings.",
                style: TextStyle(color: Color(0xFF9E9E9E))),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => setState(() => _showCreateForm = true),
              icon: const Icon(Icons.add, size: 18),
              label: const Text("Create Listing"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF673AB7),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingsGrid(List<Map<String, dynamic>> listings) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: listings.map((listing) => _buildListingCard(listing)).toList(),
    );
  }

  Widget _buildListingCard(Map<String, dynamic> listing) {
    final status = listing['status'] ?? 'draft';
    final statusColor = status == 'active' ? Colors.green : (status == 'draft' ? Colors.orange : Colors.grey);
    final isEquipment = listing['category'] == 'Equipment';

    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF5F5F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E5F5),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  image: listing['image_1'] != null
                      ? DecorationImage(image: NetworkImage(listing['image_1']), fit: BoxFit.cover)
                      : null,
                ),
                child: listing['image_1'] == null
                    ? Center(child: Icon(isEquipment ? Icons.camera_alt : Icons.meeting_room, size: 40, color: const Color(0xFF673AB7)))
                    : null,
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(4)),
                  child: Text(status[0].toUpperCase() + status.substring(1),
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFF3E5F5), borderRadius: BorderRadius.circular(4)),
                  child: Text(
                    isEquipment ? (listing['sub_category'] ?? 'Equipment') : 'Studio',
                    style: const TextStyle(fontSize: 10, color: Color(0xFF673AB7), fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                Text(listing['listing_title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 10),
                _cardInfoRow("Price", "₹${listing['price_per_hour'] ?? 0}/hour"),
                const SizedBox(height: 4),
                _cardInfoRow("Bookings", "${listing['total_bookings'] ?? 0}"),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _editingListing = listing),
                      child: const Text("Edit", style: TextStyle(fontSize: 12, color: Color(0xFF673AB7))),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 18, color: Colors.grey),
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'view', child: Text("View Details", style: TextStyle(fontSize: 13))),
                        const PopupMenuItem(value: 'delete', child: Text("Delete Listing", style: TextStyle(fontSize: 13, color: Colors.red))),
                      ],
                      onSelected: (val) {
                        if (val == 'view') {
                           setState(() => _viewingListing = listing);
                        } else if (val == 'delete') {
                           _deleteListing(listing['id']);
                        }
                      },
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

  Widget _cardInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF9E9E9E))),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// ════════════════════════════════════════════
// VIEW LISTING DETAIL WIDGET
// ════════════════════════════════════════════
class _ViewListingDetail extends StatelessWidget {
  final Map<String, dynamic> listing;
  final VoidCallback onBack;

  const _ViewListingDetail({required this.listing, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final isEquipment = listing['category'] == 'Equipment';
    final images = [
      listing['image_1'],
      listing['image_2'],
      listing['image_3'],
      listing['image_4'],
      listing['image_5'],
    ].where((url) => url != null).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photos section
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    Container(
                      height: 300,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: images.isNotEmpty 
                          ? DecorationImage(image: NetworkImage(images[0]!), fit: BoxFit.cover)
                          : null,
                        color: Colors.grey[100],
                      ),
                      child: images.isEmpty ? const Center(child: Icon(Icons.image, size: 64, color: Colors.grey)) : null,
                    ),
                    if (images.length > 1) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 80,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: images.length - 1,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (ctx, i) => Container(
                            width: 80,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              image: DecorationImage(image: NetworkImage(images[i+1]!), fit: BoxFit.cover),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 40),
              // Info Section
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _badge(listing['category'] ?? ''),
                    const SizedBox(height: 8),
                    Text(listing['listing_title'] ?? '', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Text(listing['short_description'] ?? '', style: TextStyle(fontSize: 16, color: Colors.grey[600], height: 1.5)),
                    const SizedBox(height: 32),
                    
                    const Text("Pricing", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _infoBox("₹${listing['price_per_hour']}/hr", "Hourly Rate"),
                        const SizedBox(width: 16),
                        _infoBox("₹${listing['price_per_day']}/day", "Daily Rate"),
                        const SizedBox(width: 16),
                        _infoBox("${listing['minimum_booking_hours']} hrs", "Min Booking"),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (isEquipment) ...[
                      const Text("Specifications", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 8),
                      Text("Brand: ${listing['brand'] ?? 'N/A'}", style: const TextStyle(fontWeight: FontWeight.w500)),
                      Text("Model: ${listing['model'] ?? 'N/A'}", style: const TextStyle(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 8),
                      Text(listing['specifications'] ?? '', style: const TextStyle(height: 1.4)),
                    ] else if (listing['amenities'] != null) ...[
                      const Text("Amenities", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: (listing['amenities'] as List).map((a) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: const Color(0xFFF0F2F5), borderRadius: BorderRadius.circular(20)),
                          child: Text(a.toString(), style: const TextStyle(fontSize: 12)),
                        )).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          const Divider(),
          const SizedBox(height: 32),
          
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Location", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: Color(0xFF673AB7), size: 20),
                        const SizedBox(width: 8),
                        Text(listing['location_address'] ?? 'No address provided'),
                      ],
                    ),
                    const SizedBox(height: 32),
                    const Text("Rules & Policy", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 8),
                    Text(listing['rules'] ?? 'No rules specified', style: const TextStyle(height: 1.5)),
                    const SizedBox(height: 12),
                    Text("Cancellation: ${listing['cancellation_policy']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Rental Requirements", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 16),
                    _reqItem(Icons.verified_user, "ID Verification", listing['id_verification_required']),
                    _reqItem(Icons.security, "Insurance Required", listing['insurance_required']),
                    _reqItem(Icons.person, "Min Age: ${listing['min_age']}+", true),
                    if (listing['delivery_available'] == true) _reqItem(Icons.local_shipping, "Delivery Available", true),
                    const SizedBox(height: 16),
                    const Text("Operating Hours", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 8),
                    _reqItem(Icons.access_time, "${listing['opening_time']} - ${listing['closing_time']}", true),
                    if (listing['terms_pdf_url'] != null) ...[
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () => launchUrl(Uri.parse(listing['terms_pdf_url'])),
                        icon: const Icon(Icons.picture_as_pdf, size: 18),
                        label: const Text("View Terms & Conditions"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF673AB7),
                          side: const BorderSide(color: Color(0xFF673AB7)),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(String text) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFF3E5F5), borderRadius: BorderRadius.circular(4)), child: Text(text, style: const TextStyle(color: Color(0xFF673AB7), fontWeight: FontWeight.bold, fontSize: 12)));
  Widget _infoBox(String val, String label) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFEEEEEE))), child: Column(children: [Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF673AB7))), Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey))]));
  Widget _reqItem(IconData icon, String label, bool active) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [Icon(icon, size: 20, color: active ? Colors.green : Colors.grey), const SizedBox(width: 12), Text(label, style: TextStyle(color: active ? Colors.black87 : Colors.grey, decoration: active ? null : TextDecoration.lineThrough))]));
}

class _CreateListingForm extends StatefulWidget {
  final String? vendorId;
  final Map<String, dynamic>? editingData;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  const _CreateListingForm({
    required this.vendorId,
    this.editingData,
    required this.onCancel,
    required this.onSaved,
  });

  @override
  State<_CreateListingForm> createState() => _CreateListingFormState();
}

class _CreateListingFormState extends State<_CreateListingForm> {
  final supabase = Supabase.instance.client;
  int _currentStep = 1;
  final int _totalSteps = 8;
  bool _isLoading = false;

  String _listingType = ''; 

  final _titleController = TextEditingController();
  final _shortDescController = TextEditingController();
  String _subCategory = '';

  final _areaSqftController = TextEditingController();
  final _capacityController = TextEditingController();
  final List<String> _selectedAmenities = [];
  final _includedEquipmentController = TextEditingController();

  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  String _condition = 'New';
  final _specificationsController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _depositController = TextEditingController();
  
  // Step 5: Location & Delivery
  final _addressController = TextEditingController();
  bool _deliveryAvailable = false;

  // Step 6: Rental Requirements
  bool _idVerificationRequired = false;
  final _minAgeController = TextEditingController(text: '18');
  bool _insuranceRequired = false;
  PlatformFile? _termsPdfFile;

  final _pricePerHourController = TextEditingController();
  final _pricePerDayController = TextEditingController();
  final _minBookingController = TextEditingController(text: '1');

  final List<PlatformFile?> _images = [null, null, null, null, null];

  String _cancellationPolicy = 'flexible';
  final _rulesController = TextEditingController();
  
  // Timing
  final _openingTimeController = TextEditingController(text: '09:00');
  final _closingTimeController = TextEditingController(text: '22:00');

  final List<String> _allAmenities = [
    'WiFi', 'Air Conditioning', 'Parking', 'Green Room', 'Makeup Room',
    'Washroom', 'Pantry', 'Coffee/Tea', 'Sound Proofing', 'Natural Light',
    'Blackout Curtains', 'Infinity Cove', 'Chroma Wall', 'Props Room',
    'Changing Room', 'Reception Area', 'Waiting Lounge', 'Security',
  ];

  final List<String> _studioTypes = [
    'Photography Studio', 'Video Studio', 'Sound Studio', 'Podcast Studio',
    'Dance Studio', 'Art Studio', 'Rehearsal Studio', 'Content Studio',
  ];

  final List<String> _equipmentTypes = [
    'Camera Body', 'Camera Lens', 'Lighting Kit', 'Audio/Mic',
    'Tripod/Stabilizer', 'Drone', 'Monitor', 'Backdrop',
    'Reflector', 'Editing Workstation', 'Accessories',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.editingData != null) {
      final d = widget.editingData!;
      _listingType = d['category'] ?? '';
      _titleController.text = d['listing_title'] ?? '';
      _shortDescController.text = d['short_description'] ?? '';
      _subCategory = d['sub_category'] ?? '';
      
      _areaSqftController.text = (d['area_sqft'] ?? '').toString();
      _capacityController.text = (d['capacity'] ?? '').toString();
      if (d['amenities'] != null) {
        _selectedAmenities.addAll(List<String>.from(d['amenities']));
      }

      _addressController.text = d['location_address'] ?? '';
      _deliveryAvailable = d['delivery_available'] ?? false;
      _idVerificationRequired = d['id_verification_required'] ?? false;
      _minAgeController.text = (d['min_age'] ?? '18').toString();
      _insuranceRequired = d['insurance_required'] ?? false;

      _brandController.text = d['brand'] ?? '';
      _modelController.text = d['model'] ?? '';
      _specificationsController.text = d['specifications'] ?? '';
      _quantityController.text = (d['quantity'] ?? '1').toString();
      _depositController.text = (d['deposit_amount'] ?? '').toString();

      _pricePerHourController.text = (d['price_per_hour'] ?? '').toString();
      _pricePerDayController.text = (d['price_per_day'] ?? '').toString();
      _minBookingController.text = (d['minimum_booking_hours'] ?? '1').toString();
      _rulesController.text = d['rules'] ?? '';
      _cancellationPolicy = d['cancellation_policy'] ?? 'flexible';
      _openingTimeController.text = d['opening_time'] ?? '09:00';
      _closingTimeController.text = d['closing_time'] ?? '22:00';
    }
  }

  Future<void> _pickImage(int index) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null) setState(() => _images[index] = result.files.first);
  }

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null) setState(() => _termsPdfFile = result.files.first);
  }

  Future<void> _saveListing() async {
    setState(() => _isLoading = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null || widget.vendorId == null) throw Exception("User not logged in or vendor ID missing");
      print("Saving listing for vendor_id: ${widget.vendorId}");

      // Initialize with existing data if editing
      List<String?> imageUrls = List.filled(5, null);
      String? pdfUrl;
      if (widget.editingData != null) {
        imageUrls[0] = widget.editingData!['image_1'];
        imageUrls[1] = widget.editingData!['image_2'];
        imageUrls[2] = widget.editingData!['image_3'];
        imageUrls[3] = widget.editingData!['image_4'];
        imageUrls[4] = widget.editingData!['image_5'];
        pdfUrl = widget.editingData!['terms_pdf_url'];
      }

      // Upload new images if picked
      for (int i = 0; i < 5; i++) {
        if (_images[i] != null && _images[i]!.bytes != null) {
          try {
            final ext = _images[i]!.extension ?? 'jpg';
            final fileName = '${widget.vendorId}_listing_${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
            await supabase.storage.from('vendor-listings').uploadBinary(
              fileName, _images[i]!.bytes!,
              fileOptions: const FileOptions(upsert: true),
            );
            imageUrls[i] = supabase.storage.from('vendor-listings').getPublicUrl(fileName);
          } catch (e) {
            print("Error uploading image $i: $e");
          }
        }
      }

      if (_termsPdfFile != null && _termsPdfFile!.bytes != null) {
        final fileName = '${widget.vendorId}_terms_${DateTime.now().millisecondsSinceEpoch}.pdf';
        await supabase.storage.from('vendor-listings').uploadBinary(
          fileName, _termsPdfFile!.bytes!,
          fileOptions: const FileOptions(upsert: true),
        );
        pdfUrl = supabase.storage.from('vendor-listings').getPublicUrl(fileName);
      }

      final listingData = {
        'vendor_id': widget.vendorId,
        'listing_title': _titleController.text.trim(),
        'short_description': _shortDescController.text.trim(),
        'category': _listingType,
        'sub_category': _subCategory,
        'price_per_hour': double.tryParse(_pricePerHourController.text) ?? 0,
        'price_per_day': double.tryParse(_pricePerDayController.text) ?? 0,
        'minimum_booking_hours': int.tryParse(_minBookingController.text) ?? 1,
        'cancellation_policy': _cancellationPolicy,
        'rules': _rulesController.text.trim(),
        'location_address': _addressController.text.trim(),
        'delivery_available': _deliveryAvailable,
        'id_verification_required': _idVerificationRequired,
        'min_age': int.tryParse(_minAgeController.text) ?? 18,
        'insurance_required': _insuranceRequired,
        'terms_pdf_url': pdfUrl,
        'image_1': imageUrls[0],
        'image_2': imageUrls[1],
        'image_3': imageUrls[2],
        'image_4': imageUrls[3],
        'image_5': imageUrls[4],
        'status': 'active',
        'opening_time': _openingTimeController.text.trim(),
        'closing_time': _closingTimeController.text.trim(),
      };

      if (_listingType == 'Studio') {
        listingData['area_sqft'] = int.tryParse(_areaSqftController.text) ?? 0;
        listingData['capacity'] = int.tryParse(_capacityController.text) ?? 0;
        listingData['amenities'] = _selectedAmenities;
      } else if (_listingType == 'Equipment') {
        listingData['brand'] = _brandController.text.trim();
        listingData['model'] = _modelController.text.trim();
        listingData['specifications'] = _specificationsController.text.trim();
        listingData['quantity'] = int.tryParse(_quantityController.text) ?? 1;
        listingData['deposit_amount'] = double.tryParse(_depositController.text) ?? 0;
      }

      if (widget.editingData != null) {
        final updateRes = await supabase
            .from('vendor_listings')
            .update(listingData)
            .eq('id', widget.editingData!['id'])
            .select();

        if (updateRes.isEmpty) {
          throw Exception("Could not find listing to update. (ID: ${widget.editingData!['id']})");
        }
        print("Updated successfully: $updateRes");
      } else {
        await supabase.from('vendor_listings').insert(listingData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.editingData != null ? "Listing updated successfully!" : "Listing created successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        widget.onSaved();
      }
    } catch (e, stackTrace) {
      print("SAVE ERROR: $e");
      print(stackTrace);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red, duration: const Duration(seconds: 5)));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: widget.onCancel,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text("Back to Listings", style: TextStyle(fontSize: 13, color: Colors.grey[600])),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text("Create New Listing", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildProgressBar(),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[100]!),
            ),
            child: _buildStepContent(),
          ),
          const SizedBox(height: 24),
          _buildNavigationButtons(),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    double progress = _currentStep / _totalSteps;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Step $_currentStep of $_totalSteps", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey)),
            Text("${(progress * 100).toInt()}% Complete", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(value: progress, minHeight: 4, backgroundColor: const Color(0xFFF3E5F5), valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF673AB7))),
        ),
      ],
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 1: return _buildStep1Type();
      case 2: return _buildStep2Overview();
      case 3: return _buildStep3Details();
      case 4: return _buildStep4Pricing();
      case 5: return _buildStep5Location();
      case 6: return _buildStep6Requirements();
      case 7: return _buildStep7Images();
      case 8: return _buildStep8Review();
      default: return const SizedBox();
    }
  }

  Widget _buildStep1Type() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("What are you listing?", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text("Choose the type of listing you want to create", style: TextStyle(fontSize: 13, color: Colors.grey[500])),
        const SizedBox(height: 32),
        Row(
          children: [
            _buildTypeCard('Studio', Icons.meeting_room, 'Photography studio, video studio,\netc.', '🏢'),
            const SizedBox(width: 16),
            _buildTypeCard('Equipment', Icons.camera_alt, 'Camera, lens, lighting,\netc.', '📷'),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeCard(String type, IconData icon, String desc, String emoji) {
    final isSelected = _listingType == type;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _listingType = type),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF3E5F5) : const Color(0xFFF8F9FC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? const Color(0xFF673AB7) : Colors.grey[200]!, width: isSelected ? 2 : 1),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 40)),
              const SizedBox(height: 16),
              Text(type, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFF673AB7) : Colors.black87)),
              const SizedBox(height: 8),
              Text(desc, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep2Overview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Overview", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text("Basic information about your listing", style: TextStyle(fontSize: 13, color: Colors.grey[500])),
        const SizedBox(height: 24),
        _buildLabel("Listing Title *"),
        const SizedBox(height: 6),
        TextFormField(controller: _titleController, decoration: _inputDecor("e.g., Professional Photography Studio A")),
        const SizedBox(height: 20),
        _buildLabel("Category *"),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _subCategory.isEmpty ? null : _subCategory,
          decoration: _inputDecor("Select type"),
          items: (_listingType == 'Studio' ? _studioTypes : _equipmentTypes).map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (val) => setState(() => _subCategory = val!),
        ),
        const SizedBox(height: 20),
        _buildLabel("Short Description *"),
        const SizedBox(height: 6),
        TextFormField(controller: _shortDescController, maxLines: 3, decoration: _inputDecor("Describe your listing...")),
      ],
    );
  }

  Widget _buildStep3Details() {
    if (_listingType == 'Studio') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Studio Details", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Area (sq ft) *"), const SizedBox(height: 6), TextFormField(controller: _areaSqftController, keyboardType: TextInputType.number, decoration: _inputDecor("e.g., 500"))])),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Capacity *"), const SizedBox(height: 6), TextFormField(controller: _capacityController, keyboardType: TextInputType.number, decoration: _inputDecor("e.g., 10"))])),
            ],
          ),
          const SizedBox(height: 24),
          _buildLabel("Amenities"),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: _allAmenities.map((a) {
            final isSelected = _selectedAmenities.contains(a);
            return FilterChip(label: Text(a, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : Colors.black87)), selected: isSelected, onSelected: (v) => setState(() => v ? _selectedAmenities.add(a) : _selectedAmenities.remove(a)), selectedColor: const Color(0xFF673AB7), checkmarkColor: Colors.white, backgroundColor: const Color(0xFFF5F7FA), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)));
          }).toList()),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Equipment Details", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Brand *"), const SizedBox(height: 6), TextFormField(controller: _brandController, decoration: _inputDecor("e.g., Sony"))])),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Model *"), const SizedBox(height: 6), TextFormField(controller: _modelController, decoration: _inputDecor("e.g., A7S III"))])),
            ],
          ),
          const SizedBox(height: 24),
          _buildLabel("Specifications"),
          const SizedBox(height: 6),
          TextFormField(controller: _specificationsController, maxLines: 3, decoration: _inputDecor("e.g., 4K 120fps...")),
        ],
      );
    }
  }

  Widget _buildStep4Pricing() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Pricing & Policies", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Price per Hour (₹) *"), const SizedBox(height: 6), TextFormField(controller: _pricePerHourController, keyboardType: TextInputType.number, decoration: _inputDecor("e.g., 500"))])),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Price per Day (₹)"), const SizedBox(height: 6), TextFormField(controller: _pricePerDayController, keyboardType: TextInputType.number, decoration: _inputDecor("e.g., 3000"))])),
          ],
        ),
        const SizedBox(height: 24),
        _buildLabel("Cancellation Policy"),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(value: _cancellationPolicy, decoration: _inputDecor("Select policy"), items: const [DropdownMenuItem(value: 'flexible', child: Text("Flexible - 24 hrs")), DropdownMenuItem(value: 'moderate', child: Text("Moderate - 3 days")), DropdownMenuItem(value: 'strict', child: Text("Strict"))], onChanged: (v) => setState(() => _cancellationPolicy = v!)),
        const SizedBox(height: 24),
        const Text("Operating Hours", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Opening Time"), const SizedBox(height: 6), TextFormField(controller: _openingTimeController, decoration: _inputDecor("e.g., 09:00 AM"))])),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("Closing Time"), const SizedBox(height: 6), TextFormField(controller: _closingTimeController, decoration: _inputDecor("e.g., 10:00 PM"))])),
          ],
        ),
      ],
    );
  }

  // ══════════════════════════════════
  // NEW STEP 5: Location & Delivery
  // ══════════════════════════════════
  Widget _buildStep5Location() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Location & Delivery", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text("Setup fulfillment options", style: TextStyle(fontSize: 13, color: Colors.grey[500])),
        const SizedBox(height: 24),
        _buildLabel("Listing Location *"),
        const SizedBox(height: 6),
        TextFormField(
          controller: _addressController,
          decoration: _inputDecor("Enter full address or city"),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Delivery Available", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  Text("Offer delivery for this listing", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
              Switch(
                value: _deliveryAvailable,
                onChanged: (v) => setState(() => _deliveryAvailable = v),
                activeColor: const Color(0xFF673AB7),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════
  // NEW STEP 6: Rental Requirements
  // ══════════════════════════════════
  Widget _buildStep6Requirements() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Rental Requirements", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text("Compliance and eligibility settings", style: TextStyle(fontSize: 13, color: Colors.grey[500])),
        const SizedBox(height: 24),
        _buildRequirementToggle("ID Verification Required", "Require renters to verify their identity", _idVerificationRequired, (v) => setState(() => _idVerificationRequired = v)),
        const SizedBox(height: 16),
        _buildLabel("Minimum Age"),
        const SizedBox(height: 6),
        TextFormField(controller: _minAgeController, keyboardType: TextInputType.number, decoration: _inputDecor("e.g., 18")),
        const SizedBox(height: 16),
        _buildRequirementToggle("Insurance Required", "Require renters to have equipment insurance", _insuranceRequired, (v) => setState(() => _insuranceRequired = v)),
        const SizedBox(height: 24),
        _buildLabel("Terms and Condition (PDF)"),
        const SizedBox(height: 12),
        InkWell(
          onTap: _pickPdf,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[300]!, style: BorderStyle.solid)),
            child: Column(
              children: [
                const Icon(Icons.cloud_upload_outlined, size: 32, color: Colors.grey),
                const SizedBox(height: 8),
                Text(
                  _termsPdfFile?.name ?? (widget.editingData?['terms_pdf_url'] != null ? "Terms PDF already uploaded" : "Upload custom Terms and Conditions"),
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const Text("PDF format (up to 5MB)", style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRequirementToggle(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: value ? const Color(0xFFF3E5F5) : const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: value ? const Color(0xFF673AB7) : Colors.grey[200]!)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey))]),
          Switch(value: value, onChanged: onChanged, activeColor: const Color(0xFF673AB7)),
        ],
      ),
    );
  }

  Widget _buildStep7Images() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Photos", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 24),
        Wrap(spacing: 12, runSpacing: 12, children: List.generate(5, (i) => _buildImageBox(i))),
      ],
    );
  }

  Widget _buildImageBox(int index) {
    return InkWell(
      onTap: () => _pickImage(index),
      child: Container(width: 140, height: 110, decoration: BoxDecoration(color: const Color(0xFFF5F7FA), borderRadius: BorderRadius.circular(8), border: Border.all(color: _images[index] != null ? const Color(0xFF4CAF50) : Colors.grey[300]!)), child: _images[index] != null ? const Center(child: Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 28)) : const Center(child: Icon(Icons.cloud_upload, color: Colors.grey, size: 28))),
    );
  }

  Widget _buildStep8Review() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Review & Publish", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 24),
        _reviewRow("Title", _titleController.text),
        _reviewRow("Category", _subCategory),
        _reviewRow("Price", "₹${_pricePerHourController.text}/hr"),
        _reviewRow("Location", _addressController.text),
        _reviewRow("Hours", "${_openingTimeController.text} - ${_closingTimeController.text}"),
        _reviewRow("Age Req.", "${_minAgeController.text}+"),
      ],
    );
  }

  Widget _reviewRow(String label, String value) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [SizedBox(width: 100, child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey))), Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)))]));

  Widget _buildNavigationButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_currentStep > 1) OutlinedButton(onPressed: () => setState(() => _currentStep--), child: const Text("Back")) else const SizedBox(),
        ElevatedButton(
          onPressed: _isLoading ? null : () { if (_currentStep < _totalSteps) setState(() => _currentStep++); else _saveListing(); },
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF673AB7), foregroundColor: Colors.white),
          child: _isLoading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text(_currentStep == _totalSteps ? "Publish Listing" : "Continue"),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) => Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13));
  InputDecoration _inputDecor(String hint) => InputDecoration(hintText: hint, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[200]!)));
}
