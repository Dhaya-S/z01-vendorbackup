import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/vendor_service.dart';
import '../../core/upload_service.dart';

class CreateServiceScreen extends StatefulWidget {
  final Map<String, dynamic>? editingData;
  const CreateServiceScreen({super.key, this.editingData});

  @override
  State<CreateServiceScreen> createState() => _CreateServiceScreenState();
}

class _CreateServiceScreenState extends State<CreateServiceScreen> {
  int _currentStep = 0;
  bool _isLoading = false;

  // --- Step 1 State ---
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _streetAddressCtrl = TextEditingController();
  double? _latitude;
  double? _longitude;
  
  final _availableCategories = ['Photographer', 'Videographer', 'Editor', 'Director', 'Drone Pilot', 'Lighting Tech'];
  String _category = 'Photographer';
  
  final _availableTags = ['Portrait', 'Events', 'Drone', 'Editing', 'Cinematic', 'Commercial'];
  List<String> _featureTags = [];

  // --- Step 2 State ---
  String? _coverImage;
  List<String?> _galleryImages = [null, null, null];

  // --- Step 3 State ---
  final _primaryEqCtrl = TextEditingController();
  final _techExpCtrl = TextEditingController();
  final _prodSkillsCtrl = TextEditingController();
  final _yearsExpCtrl = TextEditingController();
  
  final _availableIncludedServices = ['Lighting Setup', 'Editing Support', 'Travel Support', 'Equipment Support'];
  List<String> _includedServices = [];
  
  final _availableDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  List<String> _workingDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  
  String _availableFrom = '9:00 AM';
  String _availableUntil = '8:00 PM';
  
  final _maxHoursOptions = ['6 hrs', '8 hrs', '10 hrs', '12 hrs'];
  String _maxHours = '8 hrs';
  
  final _minBookingOptions = ['1 hr', '2 hrs', '4 hrs', '6 hrs', '8 hrs'];
  String _minBooking = '6 hrs';
  
  final _travelBufferOptions = ['No buffer', '30 mins', '1 hour', '2 hours'];
  String _travelBuffer = '1 hour';
  
  List<String> _unavailableDates = [];
  List<String> _dateChips = [];

  // --- Step 4 State ---
  final _cancellationCtrl = TextEditingController();
  final _usageRulesCtrl = TextEditingController();
  final _bookingInstCtrl = TextEditingController();
  bool _instantBooking = true;

  @override
  void initState() {
    super.initState();
    _generateDateChips();
    if (widget.editingData != null) {
      _loadEditingData(widget.editingData!);
    }
  }

  void _generateDateChips() {
    final now = DateTime.now();
    for (int i = 1; i <= 14; i++) {
      final d = now.add(Duration(days: i));
      _dateChips.add(DateFormat('MMM d').format(d));
    }
  }

  void _loadEditingData(Map<String, dynamic> data) {
    _nameCtrl.text = data['listing_title'] ?? '';
    _priceCtrl.text = data['price_per_day']?.toString() ?? data['price_per_hour']?.toString() ?? '';
    _category = data['sub_category'] ?? 'Photographer';
    if (!_availableCategories.contains(_category)) _category = _availableCategories.first;
    
    _coverImage = (data['image_1'] != null && data['image_1'].toString().isNotEmpty) ? data['image_1'] : null;
    _galleryImages = [
      (data['image_2'] != null && data['image_2'].toString().isNotEmpty) ? data['image_2'] : null,
      (data['image_3'] != null && data['image_3'].toString().isNotEmpty) ? data['image_3'] : null,
      (data['image_4'] != null && data['image_4'].toString().isNotEmpty) ? data['image_4'] : null,
    ];

    _locationCtrl.text = data['location_address'] ?? data['street_address'] ?? '';
    _streetAddressCtrl.text = data['street_address'] ?? data['location_address'] ?? '';
    _latitude = data['location_lat'] != null ? double.tryParse(data['location_lat'].toString()) : null;
    _longitude = data['location_lng'] != null ? double.tryParse(data['location_lng'].toString()) : null;

    // For manpower, custom JSON is saved in 'skills' or 'specifications' depending on the backend state.
    // It is primarily saved to 'skills'. We will check both.
    final jsonStr = data['skills'] ?? data['specifications'];
    if (jsonStr != null) {
      try {
        final specs = jsonDecode(jsonStr);
        _descCtrl.text = specs['description'] ?? '';
        _depositCtrl.text = specs['deposit']?.toString() ?? '';
        _featureTags = List<String>.from(specs['featureTags'] ?? []);
        
        _primaryEqCtrl.text = specs['primaryEquipment'] ?? '';
        _techExpCtrl.text = specs['technicalExpertise'] ?? '';
        _prodSkillsCtrl.text = specs['productionSkills'] ?? '';
        _yearsExpCtrl.text = specs['yearsOfExperience'] ?? '';
        
        _includedServices = List<String>.from(specs['includedServices'] ?? []);
        _workingDays = List<String>.from(specs['workingDays'] ?? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']);
        
        _availableFrom = specs['availableFrom'] ?? '9:00 AM';
        _availableUntil = specs['availableUntil'] ?? '8:00 PM';
        _maxHours = specs['maxHours'] ?? '8 hrs';
        _minBooking = specs['minBooking'] ?? '6 hrs';
        _travelBuffer = specs['travelBuffer'] ?? '1 hour';
        _unavailableDates = List<String>.from(specs['unavailableDates'] ?? []);
        
        _cancellationCtrl.text = specs['cancellationPolicy'] ?? '';
        _usageRulesCtrl.text = specs['usageRules'] ?? '';
        _bookingInstCtrl.text = specs['bookingInstructions'] ?? '';
        _instantBooking = specs['instantBooking'] ?? true;
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _depositCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _streetAddressCtrl.dispose();
    _primaryEqCtrl.dispose();
    _techExpCtrl.dispose();
    _prodSkillsCtrl.dispose();
    _yearsExpCtrl.dispose();
    _cancellationCtrl.dispose();
    _usageRulesCtrl.dispose();
    _bookingInstCtrl.dispose();
    super.dispose();
  }

  Future<String> _stablePath(XFile picked) async {
    final bytes = await picked.readAsBytes();
    final ext = picked.name.contains('.') ? picked.name.split('.').last : 'jpg';
    final rand = Random().nextInt(999999);
    final tempDir = await getApplicationDocumentsDirectory();
    final tmp = File('${tempDir.path}/svc_img_$rand.$ext');
    await tmp.writeAsBytes(bytes);
    return tmp.path;
  }

  Future<void> _pickImage(bool isCover, int index) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      final stablePath = await _stablePath(picked);
      setState(() {
        if (isCover) {
          _coverImage = stablePath;
        } else {
          _galleryImages[index] = stablePath;
        }
      });
    }
  }

  bool _validateCurrentStep() {
    if (_currentStep == 0) {
      if (_nameCtrl.text.trim().isEmpty) { _showError('Enter full name / service title'); return false; }
      if (_priceCtrl.text.trim().isEmpty) { _showError('Enter price per event'); return false; }
    } else if (_currentStep == 1) {
      if (_coverImage == null) { _showError('Cover image is required'); return false; }
    }
    return true;
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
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
        final parts = [
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea,
        ].where((p) => p != null && p.trim().isNotEmpty).toList();
        final fullAddress = parts.join(', ');
        _streetAddressCtrl.text = fullAddress;
        _locationCtrl.text = fullAddress;
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _publishListing() async {
    setState(() => _isLoading = true);
    try {
      String finalCoverUrl = _coverImage ?? '';
      List<String?> finalGalleryUrls = [..._galleryImages];

      final uploadService = UploadService();
      if (finalCoverUrl.isNotEmpty && !finalCoverUrl.startsWith('http')) {
        finalCoverUrl = await uploadService.uploadImage(finalCoverUrl);
      }
      for (int i = 0; i < finalGalleryUrls.length; i++) {
        if (finalGalleryUrls[i] != null && !finalGalleryUrls[i]!.startsWith('http')) {
          finalGalleryUrls[i] = await uploadService.uploadImage(finalGalleryUrls[i]!);
        }
      }

      final specs = {
        'description': _descCtrl.text.trim(),
        'deposit': _depositCtrl.text.trim(),
        'featureTags': _featureTags,
        'primaryEquipment': _primaryEqCtrl.text.trim(),
        'technicalExpertise': _techExpCtrl.text.trim(),
        'productionSkills': _prodSkillsCtrl.text.trim(),
        'yearsOfExperience': _yearsExpCtrl.text.trim(),
        'includedServices': _includedServices,
        'workingDays': _workingDays,
        'availableFrom': _availableFrom,
        'availableUntil': _availableUntil,
        'maxHours': _maxHours,
        'minBooking': _minBooking,
        'travelBuffer': _travelBuffer,
        'unavailableDates': _unavailableDates,
        'cancellationPolicy': _cancellationCtrl.text.trim(),
        'usageRules': _usageRulesCtrl.text.trim(),
        'bookingInstructions': _bookingInstCtrl.text.trim(),
        'instantBooking': _instantBooking,
      };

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

      final payload = {
        if (widget.editingData != null) 'id': widget.editingData!['id'],
        'listing_title': _nameCtrl.text.trim(),
        'price_per_day': double.tryParse(_priceCtrl.text.trim()) ?? 0,
        'experience_years': int.tryParse(_yearsExpCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        'location_address': _streetAddressCtrl.text.trim(),
        'street_address': _streetAddressCtrl.text.trim(),
        'location_lat': _latitude,
        'location_lng': _longitude,
        'category': 'Manpower',
        'sub_category': _category,
        // Send the JSON in `skills` so it naturally maps to the existing backend implementation
        'skills': jsonEncode(specs),
        'image_1': finalCoverUrl,
        'image_2': finalGalleryUrls[0] ?? '',
        'image_3': finalGalleryUrls[1] ?? '',
        'image_4': finalGalleryUrls[2] ?? '',
      };

      if (widget.editingData != null) {
        final id = widget.editingData!['id'].toString();
        await VendorService().updateProduct(id, 'Manpower', payload);
      } else {
        await VendorService().listProduct(payload);
      }
      
      if (mounted) {
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ===================== WIDGET BUILDING =====================
  
  @override
  Widget build(BuildContext context) {
    final stepTitles = ['INFORMATION', 'IMAGES', 'SPECIFICATIONS', 'POLICIES', 'REVIEW & PUBLISH'];

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFB),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () {
              if (_currentStep > 0) {
                setState(() => _currentStep--);
              } else {
                context.pop();
              }
            },
            child: Container(
              decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E1B4B), size: 18),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header & Progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('SERVICE · ${stepTitles[_currentStep]}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6B21A8), letterSpacing: 1.2)),
                      Text('Step ${_currentStep + 1} of 5', style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(5, (index) => Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: index < 4 ? 4 : 0),
                        decoration: BoxDecoration(
                          color: index <= _currentStep ? const Color(0xFF6B21A8) : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildCurrentStep(),
              ),
            ),

            // Bottom CTA
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () {
                    if (!_validateCurrentStep()) return;
                    if (_currentStep < 4) {
                      setState(() => _currentStep++);
                    } else {
                      _publishListing();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B21A8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_currentStep == 4 ? 'Publish Listing' : _currentStep == 3 ? 'Review Listing' : 'Continue', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ),
          ],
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
        const Text('Service Information', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 24),
        
        _SectionLabel('Full Name / Service Title'),
        _CustomTextField(controller: _nameCtrl, hint: 'e.g. Sarah Verma — Event Photographer', prefixIcon: Icons.people_outline_rounded),
        const SizedBox(height: 24),

        _SectionLabel('CATEGORY'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableCategories.map((cat) => _SelectableChip(
            label: cat,
            isSelected: _category == cat,
            onTap: () => setState(() => _category = cat),
          )).toList(),
        ),
        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SectionLabel('Description'),
            Text('${_descCtrl.text.length}/200', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _descCtrl,
          maxLines: 4,
          maxLength: 200,
          onChanged: (v) => setState((){}),
          decoration: InputDecoration(
            hintText: 'Tell customers about this service...',
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            counterText: '',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Price (per event)'),
                  _CustomTextField(controller: _priceCtrl, hint: '₹2,500', prefixIcon: Icons.currency_rupee, keyboardType: TextInputType.number),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel('Security Deposit'),
                  _CustomTextField(controller: _depositCtrl, hint: '₹5,000', prefixIcon: Icons.currency_rupee, keyboardType: TextInputType.number),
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
          onTap: () => _pickImage(true, 0),
          child: Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD8B4E2), style: BorderStyle.solid, width: 1.5),
            ),
            child: _coverImage != null && _coverImage!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: _coverImage!.startsWith('http')
                        ? Image.network(_coverImage!, fit: BoxFit.cover)
                        : Image.file(File(_coverImage!), fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.upload_file, color: Color(0xFF6B21A8), size: 28),
                      const SizedBox(height: 8),
                      const Text('Upload cover photo', style: TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 24),

        _SectionLabel('GALLERY'),
        Row(
          children: List.generate(3, (index) => Expanded(
            child: GestureDetector(
              onTap: () => _pickImage(false, index),
              child: Container(
                height: 90,
                margin: EdgeInsets.only(right: index < 2 ? 12 : 0),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB), style: BorderStyle.solid),
                ),
                child: _galleryImages[index] != null && _galleryImages[index]!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _galleryImages[index]!.startsWith('http')
                            ? Image.network(_galleryImages[index]!, fit: BoxFit.cover)
                            : Image.file(File(_galleryImages[index]!), fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.upload_file, color: Color(0xFF6B21A8), size: 20),
                          const SizedBox(height: 4),
                          Text('Photo ${index + 1}', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11)),
                        ],
                      ),
              ),
            ),
          )),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              const Icon(Icons.shield_outlined, color: Color(0xFF6B21A8), size: 20),
              const SizedBox(width: 12),
              Expanded(child: const Text('High-quality images increase bookings by up to 3x.', style: TextStyle(color: Color(0xFF6B21A8), fontSize: 12, fontWeight: FontWeight.w600))),
            ],
          ),
        ),
      ],
    );
  }

  // ===================== STEP 3: SPECIFICATIONS / SKILLS =====================
  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Skills & Expertise', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 24),

        _SectionLabel('Primary Equipment'),
        _CustomTextField(controller: _primaryEqCtrl, hint: 'e.g. Sony A7 IV, DJI Ronin S'),
        const SizedBox(height: 16),
        
        _SectionLabel('Technical Expertise'),
        _CustomTextField(controller: _techExpCtrl, hint: 'e.g. Adobe Premiere, DaVinci Resolve'),
        const SizedBox(height: 16),
        
        _SectionLabel('Production Skills'),
        _CustomTextField(controller: _prodSkillsCtrl, hint: 'e.g. Color grading, Sound design'),
        const SizedBox(height: 16),
        
        _SectionLabel('Years of Experience'),
        _CustomTextField(controller: _yearsExpCtrl, hint: 'e.g. 5+ years professional'),
        const SizedBox(height: 24),

        _SectionLabel('INCLUDED SERVICES'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableIncludedServices.map((a) => _SelectableChip(
            label: a,
            isSelected: _includedServices.contains(a),
            onTap: () => setState(() {
              _includedServices.contains(a) ? _includedServices.remove(a) : _includedServices.add(a);
            }),
          )).toList(),
        ),
        const SizedBox(height: 32),

        const Text('Service Availability', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 16),

        _SectionLabel('WORKING DAYS'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableDays.map((d) => _SelectableChip(
            label: d,
            isSelected: _workingDays.contains(d),
            onTap: () => setState(() {
              _workingDays.contains(d) ? _workingDays.remove(d) : _workingDays.add(d);
            }),
          )).toList(),
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _SectionLabel('AVAILABLE FROM'),
              _buildDropdown(_availableFrom, ['8:00 AM', '9:00 AM', '10:00 AM', '11:00 AM'], (v) => setState(() => _availableFrom = v!)),
            ])),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _SectionLabel('AVAILABLE UNTIL'),
              _buildDropdown(_availableUntil, ['4:00 PM', '5:00 PM', '6:00 PM', '7:00 PM', '8:00 PM'], (v) => setState(() => _availableUntil = v!)),
            ])),
          ],
        ),
        const SizedBox(height: 16),

        _SectionLabel('MAXIMUM HOURS PER DAY'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _maxHoursOptions.map((o) => _SelectableChip(
            label: o, isSelected: _maxHours == o, onTap: () => setState(() => _maxHours = o),
          )).toList(),
        ),
        const SizedBox(height: 16),

        _SectionLabel('MINIMUM BOOKING DURATION'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _minBookingOptions.map((o) => _SelectableChip(
            label: o, isSelected: _minBooking == o, onTap: () => setState(() => _minBooking = o),
          )).toList(),
        ),
        const SizedBox(height: 16),

        _SectionLabel('TRAVEL / REST BUFFER'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _travelBufferOptions.map((o) => _SelectableChip(
            label: o, isSelected: _travelBuffer == o, onTap: () => setState(() => _travelBuffer = o),
          )).toList(),
        ),
        const SizedBox(height: 16),

        _SectionLabel('UNAVAILABLE DATES'),
        const Text('Mark your personal leave, vacation, or off days.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _dateChips.map((d) => _SelectableChip(
            label: d,
            isSelected: _unavailableDates.contains(d),
            onTap: () => setState(() {
              _unavailableDates.contains(d) ? _unavailableDates.remove(d) : _unavailableDates.add(d);
            }),
          )).toList(),
        ),
        const SizedBox(height: 24),

        // Visual Previews
        _buildAvailabilityPreview(),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              const Icon(Icons.shield_outlined, color: Color(0xFF6B21A8), size: 20),
              const SizedBox(width: 12),
              Expanded(child: const Text('Bookings automatically update availability based on your working hour limits.', style: TextStyle(color: Color(0xFF6B21A8), fontSize: 12))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(String value, List<String> items, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.transparent),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
          onChanged: onChanged,
          items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 14)))).toList(),
        ),
      ),
    );
  }

  Widget _buildAvailabilityPreview() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Availability Preview', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
              const Text('Today - Demo', style: TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Booked', style: TextStyle(fontSize: 12, color: Color(0xFFB91C1C), fontWeight: FontWeight.w600)),
                Text('11:00 AM – 6 PM', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFB91C1C))),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFFEF9C3), borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$_travelBuffer buffer', style: const TextStyle(fontSize: 12, color: Color(0xFFB45309), fontWeight: FontWeight.w600)),
                const Text('6 PM – 7 PM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFB45309))),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Next Available', style: TextStyle(fontSize: 12, color: Color(0xFF15803D), fontWeight: FontWeight.w600)),
                const Text('7 PM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('9:00 AM – 8:00 PM', style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              Text('1 hrs remaining today', style: const TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  // ===================== STEP 4: POLICIES =====================
  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Policies', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B))),
        const SizedBox(height: 24),
        
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _SectionLabel('Cancellation Policy'),
          Text('${_cancellationCtrl.text.length}/200', style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        const SizedBox(height: 8),
        TextField(
          controller: _cancellationCtrl, maxLines: 3, maxLength: 200, onChanged: (v) => setState((){}),
          decoration: InputDecoration(hintText: 'e.g. 50% refund if cancelled 72 hours before t...', hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14), filled: true, fillColor: const Color(0xFFF9FAFB), counterText: '', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 24),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _SectionLabel('Usage Rules'),
          Text('${_usageRulesCtrl.text.length}/200', style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        const SizedBox(height: 8),
        TextField(
          controller: _usageRulesCtrl, maxLines: 3, maxLength: 200, onChanged: (v) => setState((){}),
          decoration: InputDecoration(hintText: 'e.g. Final edited deliverables within 7 busines...', hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14), filled: true, fillColor: const Color(0xFFF9FAFB), counterText: '', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 24),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _SectionLabel('Booking Instructions'),
          Text('${_bookingInstCtrl.text.length}/200', style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
        const SizedBox(height: 8),
        TextField(
          controller: _bookingInstCtrl, maxLines: 3, maxLength: 200, onChanged: (v) => setState((){}),
          decoration: InputDecoration(hintText: 'e.g. Please confirm availability before bookin...', hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14), filled: true, fillColor: const Color(0xFFF9FAFB), counterText: '', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Instant Booking', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                    const SizedBox(height: 4),
                    const Text('Allow customers to book without approval', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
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
        const SizedBox(height: 16),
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

        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 120, width: double.infinity,
                decoration: const BoxDecoration(color: Color(0xFFBFA8D8), borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
                child: _coverImage != null
                    ? ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(16)), child: _coverImage!.startsWith('http') ? Image.network(_coverImage!, fit: BoxFit.cover) : Image.file(File(_coverImage!), fit: BoxFit.cover))
                    : const Icon(Icons.people_outline_rounded, color: Colors.white, size: 40),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_nameCtrl.text.isEmpty ? 'Service Listing' : _nameCtrl.text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                    Text(_category, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text('₹${_priceCtrl.text}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF6B21A8))),
                        const Text(' per event', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _ReviewSection('INFORMATION', {
          'Name': _nameCtrl.text.isEmpty ? '—' : _nameCtrl.text,
          'Category': _category,
          'Description': _descCtrl.text.isEmpty ? '—' : _descCtrl.text,
        }),
        _ReviewSection('SKILLS & EXPERTISE', {
          'Primary Equipment': _primaryEqCtrl.text.isEmpty ? '—' : _primaryEqCtrl.text,
          'Technical Expertise': _techExpCtrl.text.isEmpty ? '—' : _techExpCtrl.text,
          'Production Skills': _prodSkillsCtrl.text.isEmpty ? '—' : _prodSkillsCtrl.text,
          'Years of Experience': _yearsExpCtrl.text.isEmpty ? '—' : _yearsExpCtrl.text,
        }),
        _ReviewSection('INCLUDED SERVICES', {
          'Selected': _includedServices.isEmpty ? 'None' : _includedServices.join(', '),
        }),
        _ReviewSection('AVAILABILITY', {
          'Working Days': _workingDays.isEmpty ? 'None' : _workingDays.join(', '),
          'Hours': '$_availableFrom – $_availableUntil',
          'Max Hours/Day': _maxHours,
          'Min Booking': _minBooking,
          'Travel Buffer': _travelBuffer,
        }),
        _ReviewSection('POLICIES', {
          'Cancellation': _cancellationCtrl.text.isEmpty ? '—' : _cancellationCtrl.text,
          'Instant Booking': _instantBooking ? 'Enabled' : 'Disabled',
        }),
      ],
    );
  }
}

// --- Helpers ---
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6B7280), letterSpacing: 0.5)),
    );
  }
}

class _CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? prefixIcon;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;

  const _CustomTextField({required this.controller, required this.hint, this.prefixIcon, this.keyboardType = TextInputType.text, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(12)),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400),
          prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: Colors.grey.shade500, size: 20) : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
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
