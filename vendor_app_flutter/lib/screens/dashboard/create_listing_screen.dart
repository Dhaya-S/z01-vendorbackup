import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../core/vendor_service.dart';
import '../../core/upload_service.dart';
import '../../core/constants.dart';

class CreateListingScreen extends StatefulWidget {
  final Map<String, dynamic>? editingData;
  const CreateListingScreen({super.key, this.editingData});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  int _currentStep = 0;
  bool _isLoading = false;

  // --- Step 1 State ---
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _pricePerDayCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _streetAddressCtrl = TextEditingController();
  double? _latitude;
  double? _longitude;

  String _subCategory = 'Photography';
  final List<String> _featureTags = [];

  final List<String> _studioCategories = [
    'Green Screen', 'AR/VR Capture', 'Fashion Shoot', 
    'Rehearsal', 'Event', 'Podcast', 
    'Recording', 'Photography'
  ];

  final List<String> _availableTags = [
    'Natural Light', 'Soundproof', 'Cyclorama',
    'Backdrop', 'High Ceiling', 'Infinity Wall'
  ];

  // --- Step 2 State ---
  String? _coverImagePath;
  List<String> _galleryPaths = [];

  // --- Step 3 State ---
  final _sizeCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController();
  final _lightingCtrl = TextEditingController();
  final _backdropCtrl = TextEditingController();
  final _equipmentCtrl = TextEditingController();
  
  final List<String> _amenities = [];
  final List<String> _availableAmenities = [
    'WiFi', 'AC', 'Makeup Area', 'Softbox', 'Props', 'Green Screen'
  ];

  final List<String> _equipments = [];
  final List<String> _availableEquipments = [
    'Camera', 'Lighting', 'Tripod', 'Gimbal', 'Lenses', 'Microphone', 'Drone'
  ];

  final List<String> _manpower = [];
  final List<String> _availableManpower = [
    'Cameraman', 'Lighting Assistant', 'Editor', 'Director', 'Sound Engineer', 'Makeup Artist'
  ];

  final List<String> _workingDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  final List<String> _allDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String _openingTime = '6:00 AM';
  String _closingTime = '7:00 PM';
  String _slotInterval = '30 mins';
  String _bufferTime = '30 mins';
  String _maxDuration = '4 hrs';
  String _minDuration = '1 hr';

  // --- Step 4 State ---
  final _cancellationCtrl = TextEditingController();
  final _usageRulesCtrl = TextEditingController();
  final _bookingInstCtrl = TextEditingController();
  bool _instantBooking = true;

  @override
  void initState() {
    super.initState();
    if (widget.editingData != null) {
      _loadEditingData(widget.editingData!);
    }
  }

  void _loadEditingData(Map<String, dynamic> data) {
    _nameCtrl.text = data['listing_title'] ?? '';
    _descCtrl.text = data['description'] ?? data['short_description'] ?? '';
    _priceCtrl.text = data['price_per_hour']?.toString() ?? '';
    _pricePerDayCtrl.text = data['price_per_day']?.toString() ?? '';
    _depositCtrl.text = data['deposit_amount']?.toString() ?? '';
    
    _subCategory = data['sub_category'] ?? 'Photography';
    if (!_studioCategories.contains(_subCategory)) _subCategory = _studioCategories.first;

    _coverImagePath = (data['image_1'] != null && data['image_1'].toString().isNotEmpty) ? data['image_1'] : null;
    
    _galleryPaths = <String>[
      data['image_2']?.toString() ?? '',
      data['image_3']?.toString() ?? '',
      data['image_4']?.toString() ?? '',
    ].where((url) => url.isNotEmpty).toList();

    _locationCtrl.text = data['location_address'] ?? data['street_address'] ?? '';
    _streetAddressCtrl.text = data['street_address'] ?? data['location_address'] ?? '';
    _latitude = data['location_lat'] != null ? double.tryParse(data['location_lat'].toString()) : null;
    _longitude = data['location_lng'] != null ? double.tryParse(data['location_lng'].toString()) : null;
    
    _sizeCtrl.text = data['area_sqft']?.toString() ?? '';
    _capacityCtrl.text = data['capacity']?.toString() ?? '';
    _openingTime = _formatTime(data['opening_time']?.toString() ?? '6:00 AM');
    _closingTime = _formatTime(data['closing_time']?.toString() ?? '7:00 PM');
    _amenities.clear();
    if (data['amenities'] != null) {
      if (data['amenities'] is String) {
        try {
          _amenities.addAll(List<String>.from(jsonDecode(data['amenities'])));
        } catch (_) {}
      } else if (data['amenities'] is List) {
        _amenities.addAll(List<String>.from(data['amenities']));
      }
    }
    
    _equipments.clear();
    if (data['equipments'] != null) {
      if (data['equipments'] is String) {
        try {
          _equipments.addAll(List<String>.from(jsonDecode(data['equipments'])));
        } catch (_) {}
      } else if (data['equipments'] is List) {
        _equipments.addAll(List<String>.from(data['equipments']));
      }
    }

    _manpower.clear();
    if (data['manpower'] != null) {
      if (data['manpower'] is String) {
        try {
          _manpower.addAll(List<String>.from(jsonDecode(data['manpower'])));
        } catch (_) {}
      } else if (data['manpower'] is List) {
        _manpower.addAll(List<String>.from(data['manpower']));
      }
    }
    _cancellationCtrl.text = data['cancellation_policy'] ?? '';
    _usageRulesCtrl.text = data['rules'] ?? '';
    if (data['minimum_booking_hours'] != null) {
      _minDuration = '${data['minimum_booking_hours']} hr${data['minimum_booking_hours'] == 1 ? '' : 's'}';
    }

    if (data['specifications'] != null) {
      try {
        final specs = data['specifications'] is String ? jsonDecode(data['specifications']) : data['specifications'];
        _lightingCtrl.text = specs['lightingSetup'] ?? '';
        _backdropCtrl.text = specs['backdropSetup'] ?? '';
        _equipmentCtrl.text = specs['equipmentSupport'] ?? '';
        _featureTags.clear();
        _featureTags.addAll(List<String>.from(specs['featureTags'] ?? []));
        _instantBooking = specs['instantBooking'] ?? true;
        _bookingInstCtrl.text = specs['bookingInstructions'] ?? '';
        if (specs['usageRules'] != null && _usageRulesCtrl.text.isEmpty) {
          _usageRulesCtrl.text = specs['usageRules'];
        }
        
        final availability = specs['availability'];
        if (availability != null) {
          _workingDays.clear();
          _workingDays.addAll(List<String>.from(availability['workingDays'] ?? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']));
          _slotInterval = availability['slotInterval'] ?? '30 mins';
          _bufferTime = availability['bufferTime'] ?? '30 mins';
          _maxDuration = availability['maxDuration'] ?? '4 hrs';
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _pricePerDayCtrl.dispose();
    _depositCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _streetAddressCtrl.dispose();
    _sizeCtrl.dispose();
    _capacityCtrl.dispose();
    _lightingCtrl.dispose();
    _backdropCtrl.dispose();
    _equipmentCtrl.dispose();
    _cancellationCtrl.dispose();
    _usageRulesCtrl.dispose();
    _bookingInstCtrl.dispose();
    super.dispose();
  }

  String _formatTime(String time) {
    if (time.isEmpty) return '6:00 AM';
    if (time.contains('AM') || time.contains('PM')) return time;
    final parts = time.split(':');
    if (parts.length >= 2) {
      int? hour = int.tryParse(parts[0]);
      int? minute = int.tryParse(parts[1]);
      if (hour != null && minute != null) {
        String period = hour >= 12 ? 'PM' : 'AM';
        int h12 = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
        return '$h12:${minute.toString().padLeft(2, '0')} $period';
      }
    }
    return '6:00 AM';
  }

  void _nextStep() {
    if (_currentStep < 4) {
      setState(() => _currentStep++);
    } else {
      _publishListing();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      context.pop();
    }
  }

  Future<String> _stablePath(XFile img) async {
    final bytes = await img.readAsBytes();
    final ext = img.name.contains('.') ? img.name.split('.').last : 'jpg';
    final rand = Random().nextInt(999999);
    final tempDir = await getApplicationDocumentsDirectory();
    final tmp = File('${tempDir.path}/studio_img_$rand.$ext');
    await tmp.writeAsBytes(bytes);
    return tmp.path;
  }

  Future<void> _pickCoverImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (img != null) {
      final path = await _stablePath(img);
      setState(() => _coverImagePath = path);
    }
  }

  Future<void> _fetchCurrentLocation() async {
    setState(() => _isLoading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Location services are disabled.');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw Exception('Location permissions are denied');
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied.');
      }

      Position position = await Geolocator.getCurrentPosition();
      _latitude = position.latitude;
      _longitude = position.longitude;

      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        // Build full street address: street, subLocality, locality, state
        final parts = [
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea,
        ].where((p) => p != null && p.trim().isNotEmpty).toList();
        final fullAddress = parts.join(', ');
        _streetAddressCtrl.text = fullAddress;
        _locationCtrl.text = fullAddress; // keep in sync
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickGalleryImage() async {
    if (_galleryPaths.length >= 3) return;
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (img != null) {
      final path = await _stablePath(img);
      setState(() => _galleryPaths.add(path));
    }
  }

  Future<void> _publishListing() async {
    setState(() => _isLoading = true);
    try {
      // 1. Upload Images
      String? coverUrl;
      List<String> galleryUrls = [];
      
      if (_coverImagePath != null && _coverImagePath!.isNotEmpty) {
        if (_coverImagePath!.startsWith('http')) {
          coverUrl = _coverImagePath;
        } else {
          coverUrl = await UploadService().uploadImage(_coverImagePath!);
        }
      }

      for (String path in _galleryPaths) {
        if (path.isNotEmpty) {
          if (!path.startsWith('http')) {
            galleryUrls.add(await UploadService().uploadImage(path));
          } else {
            galleryUrls.add(path);
          }
        }
      }

      // 2. Build Specifications JSON
      final specData = {
        'lightingSetup': _lightingCtrl.text,
        'backdropSetup': _backdropCtrl.text,
        'equipmentSupport': _equipmentCtrl.text,
        'featureTags': _featureTags,
        'availability': {
          'workingDays': _workingDays,
          'openingTime': _openingTime,
          'closingTime': _closingTime,
          'slotInterval': _slotInterval,
          'bufferTime': _bufferTime,
          'maxDuration': _maxDuration,
        },
        'instantBooking': _instantBooking,
        'bookingInstructions': _bookingInstCtrl.text,
        'usageRules': _usageRulesCtrl.text,
      };

      // Geocode from the full street address if lat/lng not already set
      final addressForGeocode = _streetAddressCtrl.text.trim();
      if (addressForGeocode.isNotEmpty && (_latitude == null || _longitude == null)) {
        try {
          List<Location> locations = await locationFromAddress(addressForGeocode);
          if (locations.isNotEmpty) {
            _latitude = locations.first.latitude;
            _longitude = locations.first.longitude;
          }
        } catch (_) {}
      }

      // 3. Main Payload
      final payload = {
        'listing_title': _nameCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'category': 'Studio',
        'sub_category': _subCategory,
        'price_per_hour': double.tryParse(_priceCtrl.text) ?? 0,
        'price_per_day': double.tryParse(_pricePerDayCtrl.text.trim()) ?? 0,
        'deposit_amount': double.tryParse(_depositCtrl.text) ?? 0,
        'location_address': _streetAddressCtrl.text.trim(),
        'street_address': _streetAddressCtrl.text.trim(),
        'location_lat': _latitude,
        'location_lng': _longitude,
        'area_sqft': double.tryParse(_sizeCtrl.text) ?? 0,
        'capacity': int.tryParse(_capacityCtrl.text) ?? 0,
        'opening_time': _openingTime,
        'closing_time': _closingTime,
        'minimum_booking_hours': int.tryParse(_minDuration.split(' ').first) ?? 1,
        'amenities': _amenities,
        'equipments': _equipments,
        'manpower': _manpower,
        'specifications': jsonEncode(specData),
        'cancellation_policy': _cancellationCtrl.text,
        'rules': _usageRulesCtrl.text,
        'image_1': coverUrl ?? '',
        'image_2': galleryUrls.isNotEmpty ? galleryUrls[0] : '',
        'image_3': galleryUrls.length > 1 ? galleryUrls[1] : '',
        'image_4': galleryUrls.length > 2 ? galleryUrls[2] : '',
        'status': 'active',
      };

      if (widget.editingData != null) {
        final id = widget.editingData!['id'].toString();
        await VendorService().updateProduct(id, 'Studio', payload);
      } else {
        await VendorService().listProduct(payload);
      }
      
      if (mounted) {
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == 0,
      onPopInvoked: (didPop) {
        if (!didPop) {
          _prevStep();
        }
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF6B21A8)))
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: _buildCurrentStep(),
                  ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildHeader() {
    final stepNames = [
      'INFORMATION',
      'IMAGES',
      'SPECIFICATIONS',
      'POLICIES',
      'REVIEW & PUBLISH'
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: _prevStep,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E1B4B), size: 18),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STUDIO · ${stepNames[_currentStep]}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: Color(0xFF6B21A8),
                ),
              ),
              Text(
                'Step ${_currentStep + 1} of 5',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: index == 4 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: index <= _currentStep ? const Color(0xFF6B21A8) : const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _nextStep,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6B21A8),
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: Text(
          _currentStep == 4 ? 'Publish Listing' : 'Continue',
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0: return _buildStep1();
      case 1: return _buildStep2();
      case 2: return _buildStep3();
      case 3: return _buildStep4();
      case 4: return _buildStep5();
      default: return const SizedBox();
    }
  }

  // ===================== STEP 1: INFORMATION =====================
  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Studio Information', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 24),
        
        _SectionLabel('Studio Name'),
        _CustomTextField(
          controller: _nameCtrl,
          hint: 'e.g. Vision Studio B',
          prefixIcon: Icons.web_asset_rounded,
        ),
        const SizedBox(height: 24),

        _SectionLabel('CATEGORY'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _studioCategories.map((c) => _SelectableChip(
            label: c,
            isSelected: _subCategory == c,
            onTap: () => setState(() => _subCategory = c),
          )).toList(),
        ),
        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Price (per hour)'),
                  _CustomTextField(
                    controller: _priceCtrl,
                    hint: '2,500',
                    prefixText: '₹ ',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Price (per day)'),
                  _CustomTextField(
                    controller: _pricePerDayCtrl,
                    hint: '15,000',
                    prefixText: '₹ ',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Security Deposit'),
                  _CustomTextField(
                    controller: _depositCtrl,
                    hint: '5,000',
                    prefixText: '₹ ',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        _SectionLabel('FEATURE TAGS'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableTags.map((t) => _SelectableChip(
            label: t,
            isSelected: _featureTags.contains(t),
            onTap: () => setState(() {
              _featureTags.contains(t) ? _featureTags.remove(t) : _featureTags.add(t);
            }),
          )).toList(),
        ),
        const SizedBox(height: 24),

        _SectionLabel('FULL ADDRESS'),
        Row(
          children: [
            Expanded(
              child: _CustomTextField(
                controller: _streetAddressCtrl,
                hint: 'e.g. Shop 12, Link Road, Malad, Mumbai',
                prefixIcon: Icons.location_on_outlined,
                onChanged: (v) {
                  _locationCtrl.text = v;
                  _latitude = null;
                  _longitude = null;
                },
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: _fetchCurrentLocation,
              child: Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF5FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF6B21A8).withOpacity(0.2)),
                ),
                child: const Icon(Icons.my_location_rounded, color: Color(0xFF6B21A8), size: 20),
              ),
            ),
          ],
        ),
        if (_latitude != null && _longitude != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.green, size: 14),
                const SizedBox(width: 6),
                Text(
                  'Location pinned: ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}',
                  style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ===================== STEP 2: IMAGES =====================
  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Upload Images', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 8),
        const Text('Add a cover photo and gallery images. Tap any slot to simulate upload.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 13, height: 1.4)),
        const SizedBox(height: 24),
        
        _SectionLabel('COVER IMAGE'),
        GestureDetector(
          onTap: _pickCoverImage,
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD8B4E2), style: BorderStyle.none), // Custom dashed later
            ),
            // Use CustomPaint for dashed border if needed, simplified to solid for now
            child: _coverImagePath != null && _coverImagePath!.isNotEmpty 
              ? ClipRRect(borderRadius: BorderRadius.circular(16), child: _coverImagePath!.startsWith('http') ? Image.network(_coverImagePath!, fit: BoxFit.cover) : Image.file(File(_coverImagePath!), fit: BoxFit.cover))
              : const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.upload_rounded, color: Color(0xFF6B21A8)),
                    SizedBox(height: 8),
                    Text('Upload cover photo', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
                  ],
                ),
          ),
        ),
        const SizedBox(height: 24),

        _SectionLabel('GALLERY'),
        Row(
          children: List.generate(3, (index) {
            bool hasImage = index < _galleryPaths.length && _galleryPaths[index].isNotEmpty;
            return Expanded(
              child: GestureDetector(
                onTap: hasImage ? null : _pickGalleryImage,
                child: Container(
                  height: 90,
                  margin: EdgeInsets.only(right: index == 2 ? 0 : 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: hasImage
                    ? ClipRRect(borderRadius: BorderRadius.circular(16), child: _galleryPaths[index].startsWith('http') ? Image.network(_galleryPaths[index], fit: BoxFit.cover) : Image.file(File(_galleryPaths[index]), fit: BoxFit.cover))
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.upload_rounded, color: Color(0xFF6B21A8), size: 20),
                          const SizedBox(height: 4),
                          Text('Photo ${index + 1}', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11)),
                        ],
                      ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 32),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(12)),
          child: const Center(
            child: Text('High-quality images increase bookings by up to 3x.', 
              style: TextStyle(color: Color(0xFF6B21A8), fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  // ===================== STEP 3: SPECIFICATIONS =====================
  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Studio Specifications', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 24),
        
        _SectionLabel('Studio Size (sq ft)'),
        _CustomTextField(controller: _sizeCtrl, hint: 'e.g. 1,200', keyboardType: TextInputType.number),
        const SizedBox(height: 16),
        
        _SectionLabel('Capacity (Max People)'),
        _CustomTextField(controller: _capacityCtrl, hint: 'e.g. 15', keyboardType: TextInputType.number),
        const SizedBox(height: 16),
        
        _SectionLabel('Lighting Setup'),
        _CustomTextField(controller: _lightingCtrl, hint: 'e.g. Professional LED 3-point kit'),
        const SizedBox(height: 16),
        
        _SectionLabel('Backdrop Setup'),
        _CustomTextField(controller: _backdropCtrl, hint: 'e.g. White, Black, Green'),
        const SizedBox(height: 16),
        
        _SectionLabel('Equipment Support'),
        _CustomTextField(controller: _equipmentCtrl, hint: 'e.g. Tripods, C-stands included'),
        const SizedBox(height: 24),
        
        _SectionLabel('AMENITIES'),
        Wrap(
          spacing: 10, runSpacing: 10,
          children: _availableAmenities.map((a) => _SelectableChip(
            label: a, isSelected: _amenities.contains(a),
            onTap: () => setState(() { _amenities.contains(a) ? _amenities.remove(a) : _amenities.add(a); }),
          )).toList(),
        ),
        const SizedBox(height: 24),
        
        _SectionLabel('EQUIPMENTS'),
        Wrap(
          spacing: 10, runSpacing: 10,
          children: _availableEquipments.map((e) => _SelectableChip(
            label: e, isSelected: _equipments.contains(e),
            onTap: () => setState(() { _equipments.contains(e) ? _equipments.remove(e) : _equipments.add(e); }),
          )).toList(),
        ),
        const SizedBox(height: 24),

        _SectionLabel('MANPOWER'),
        Wrap(
          spacing: 10, runSpacing: 10,
          children: _availableManpower.map((m) => _SelectableChip(
            label: m, isSelected: _manpower.contains(m),
            onTap: () => setState(() { _manpower.contains(m) ? _manpower.remove(m) : _manpower.add(m); }),
          )).toList(),
        ),
        const SizedBox(height: 32),
        
        const Text('Studio Availability', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 16),
        
        _SectionLabel('WORKING DAYS'),
        Wrap(
          spacing: 10, runSpacing: 10,
          children: _allDays.map((d) => GestureDetector(
            onTap: () => setState(() { _workingDays.contains(d) ? _workingDays.remove(d) : _workingDays.add(d); }),
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: _workingDays.contains(d) ? const Color(0xFFFAF5FF) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: _workingDays.contains(d) ? const Color(0xFF6B21A8) : Colors.grey.shade200),
              ),
              child: Center(child: Text(d, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _workingDays.contains(d) ? const Color(0xFF6B21A8) : const Color(0xFF6B7280)))),
            ),
          )).toList(),
        ),
        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_SectionLabel('OPENING TIME'), _buildDropdown(_openingTime, (v) => setState(() => _openingTime = v!))])),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_SectionLabel('CLOSING TIME'), _buildDropdown(_closingTime, (v) => setState(() => _closingTime = v!))])),
          ],
        ),
        const SizedBox(height: 24),

        _SectionLabel('SLOT INTERVAL'),
        Wrap(spacing: 10, children: ['30 mins', '1 hour', '2 hours'].map((i) => _SelectableChip(label: i, isSelected: _slotInterval == i, onTap: () => setState(() => _slotInterval = i))).toList()),
        const SizedBox(height: 24),

        _SectionLabel('BUFFER BETWEEN BOOKINGS'),
        Wrap(spacing: 10, children: ['No buffer', '15 mins', '30 mins', '1 hour'].map((b) => _SelectableChip(label: b, isSelected: _bufferTime == b, onTap: () => setState(() => _bufferTime = b))).toList()),
        const SizedBox(height: 24),

        _SectionLabel('MINIMUM BOOKING DURATION'),
        Wrap(spacing: 10, runSpacing: 10, children: ['1 hr', '2 hrs', '3 hrs', '4 hrs', '8 hrs'].map((d) => _SelectableChip(label: d, isSelected: _minDuration == d, onTap: () => setState(() => _minDuration = d))).toList()),
        const SizedBox(height: 24),

        _SectionLabel('MAXIMUM BOOKING DURATION'),
        Wrap(spacing: 10, runSpacing: 10, children: ['4 hrs', '6 hrs', '8 hrs', '10 hrs', '12 hrs', 'Full Day'].map((d) => _SelectableChip(label: d, isSelected: _maxDuration == d, onTap: () => setState(() => _maxDuration = d))).toList()),
        const SizedBox(height: 24),
        
        // Slot Preview
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Slot Preview', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                  Text('Demo booking: 10 AM - 12 PM', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6, runSpacing: 8,
                children: [
                  _SlotBadge('6 AM', 'available'), _SlotBadge('6:30 AM', 'available'), _SlotBadge('7 AM', 'available'),
                  _SlotBadge('7:30 AM', 'available'), _SlotBadge('8 AM', 'available'), _SlotBadge('8:30 AM', 'available'),
                  _SlotBadge('9 AM', 'available'), _SlotBadge('9:30 AM', 'available'), _SlotBadge('10 AM', 'booked'),
                  _SlotBadge('10:30 AM', 'booked'),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _LegendIndicator(const Color(0xFFDCFCE7), 'Available'),
                  const SizedBox(width: 12),
                  _LegendIndicator(const Color(0xFFFEE2E2), 'Booked'),
                  const SizedBox(width: 12),
                  _LegendIndicator(const Color(0xFFFEF9C3), 'Buffer'),
                ],
              )
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(12)),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Color(0xFF1E1B4B), size: 18),
              SizedBox(width: 12),
              Expanded(child: Text('Slots are automatically blocked after confirmed bookings.', style: TextStyle(color: Color(0xFF6B21A8), fontSize: 12, fontWeight: FontWeight.w500))),
            ],
          ),
        ),
      ],
    );
  }

  // ===================== STEP 4: POLICIES =====================
  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Policies', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 24),
        
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_SectionLabel('Cancellation Policy'), Text('${_cancellationCtrl.text.length}/200', style: const TextStyle(fontSize: 10, color: Colors.grey))]),
        _CustomTextField(controller: _cancellationCtrl, hint: 'e.g. 50% refund if cancelled 48 hours before', maxLines: 3, maxLength: 200),
        const SizedBox(height: 16),
        
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_SectionLabel('Usage Rules'), Text('${_usageRulesCtrl.text.length}/200', style: const TextStyle(fontSize: 10, color: Colors.grey))]),
        _CustomTextField(controller: _usageRulesCtrl, hint: 'e.g. No food inside studio. Please clean up after...', maxLines: 3, maxLength: 200),
        const SizedBox(height: 16),
        
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_SectionLabel('Booking Instructions'), Text('${_bookingInstCtrl.text.length}/200', style: const TextStyle(fontSize: 10, color: Colors.grey))]),
        _CustomTextField(controller: _bookingInstCtrl, hint: 'e.g. Please confirm availability before booking...', maxLines: 3, maxLength: 200),
        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Instant Booking', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    SizedBox(height: 4),
                    Text('Allow customers to book without approval', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
              Switch(
                value: _instantBooking,
                onChanged: (v) => setState(() => _instantBooking = v),
                activeColor: const Color(0xFF6B21A8),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===================== STEP 5: REVIEW =====================
  Widget _buildStep5() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Review & Publish', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 8),
        const Text('Review your listing before making it live.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
        const SizedBox(height: 24),
        
        // Preview Card
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 120, width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFBFA8D8), 
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16))
                ),
                child: _coverImagePath != null && _coverImagePath!.isNotEmpty 
                  ? ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: _coverImagePath!.startsWith('http') ? Image.network(_coverImagePath!, fit: BoxFit.cover) : Image.file(File(_coverImagePath!), fit: BoxFit.cover),
                    )
                  : const Center(child: Icon(Icons.web_asset_rounded, color: Colors.white, size: 40)),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_nameCtrl.text.isEmpty ? 'Studio Listing' : _nameCtrl.text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(_subCategory, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 8),
                    Text('₹${_priceCtrl.text.isEmpty ? '0' : _priceCtrl.text} per hour', style: const TextStyle(color: Color(0xFF6B21A8), fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        _ReviewSection('INFORMATION', {
          'Name': _nameCtrl.text,
          'Category': _subCategory,
          'Description': '-',
        }),
        _ReviewSection('STUDIO SPECIFICATIONS', {
          'Studio Size': _sizeCtrl.text,
          'Lighting Setup': _lightingCtrl.text,
          'Backdrop Setup': _backdropCtrl.text,
          'Equipment Support': _equipmentCtrl.text,
        }),
        _ReviewSection('AMENITIES', {
          'Selected': _amenities.isEmpty ? 'None' : _amenities.join(', ')
        }),
        _ReviewSection('EQUIPMENTS', {
          'Selected': _equipments.isEmpty ? 'None' : _equipments.join(', ')
        }),
        _ReviewSection('MANPOWER', {
          'Selected': _manpower.isEmpty ? 'None' : _manpower.join(', ')
        }),
        _ReviewSection('AVAILABILITY', {
          'Working Days': _workingDays.join(', '),
          'Hours': '$_openingTime - $_closingTime',
          'Slot Interval': _slotInterval,
          'Buffer': _bufferTime,
          'Max Duration': _maxDuration,
        }),
        _ReviewSection('POLICIES', {
          'Cancellation': _cancellationCtrl.text.isEmpty ? '-' : _cancellationCtrl.text,
          'Instant Booking': _instantBooking ? 'Enabled' : 'Disabled',
        }),
      ],
    );
  }

  Widget _buildDropdown(String value, Function(String?) onChanged) {
    List<String> items = ['6:00 AM', '7:00 AM', '8:00 AM', '9:00 AM', '10:00 AM', '5:00 PM', '6:00 PM', '7:00 PM', '8:00 PM'];
    if (!items.contains(value)) {
      items.add(value);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey),
          style: const TextStyle(fontSize: 14, color: Color(0xFF1E1B4B), fontWeight: FontWeight.w500),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

// ===================== HELPER WIDGETS =====================

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF6B7280), letterSpacing: 0.5)));
}

class _CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String? prefixText;
  final IconData? prefixIcon;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final Function(String)? onChanged;

  const _CustomTextField({required this.controller, required this.hint, this.prefixText, this.prefixIcon, this.keyboardType, this.maxLines = 1, this.maxLength, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF1E1B4B)),
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontWeight: FontWeight.normal),
        prefixText: prefixText,
        prefixStyle: const TextStyle(color: Color(0xFF6B7280), fontSize: 14, fontWeight: FontWeight.bold),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: const Color(0xFF9CA3AF), size: 20) : null,
        filled: true,
        fillColor: const Color(0xFFF3F4F6),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _SelectableChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF6B21A8) : Colors.grey.shade300),
        ),
        child: Text(label, style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500, color: isSelected ? const Color(0xFF6B21A8) : const Color(0xFF4B5563))),
      ),
    );
  }
}

class _SlotBadge extends StatelessWidget {
  final String time;
  final String status;
  const _SlotBadge(this.time, this.status);

  @override
  Widget build(BuildContext context) {
    Color bg = const Color(0xFFDCFCE7);
    Color txt = const Color(0xFF16A34A);
    if (status == 'booked') { bg = const Color(0xFFFEE2E2); txt = const Color(0xFFDC2626); }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(time, style: TextStyle(color: txt, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

class _LegendIndicator extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendIndicator(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 6),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600))
    ]);
  }
}

class _ReviewSection extends StatelessWidget {
  final String title;
  final Map<String, String> items;
  const _ReviewSection(this.title, this.items);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel(title),
          const SizedBox(height: 8),
          ...items.entries.map((e) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.key, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    e.value, 
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Color(0xFF1E1B4B))
                  ),
                ),
              ],
            ),
          ))
        ],
      ),
    );
  }
}
