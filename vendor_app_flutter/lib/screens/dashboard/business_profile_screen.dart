import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/upload_service.dart';
import '../../core/location_service.dart';
import '../../models/vendor_model.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';

/// Business Profile Screen — matches the exact right-panel UI from design mockup.
/// Loads vendor data from the API and allows editing key business information.
class BusinessProfileScreen extends StatefulWidget {
  final VendorModel? vendor;
  const BusinessProfileScreen({super.key, this.vendor});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _locationCtrl;

  // Inline location state
  late final TextEditingController _locationSearchCtrl;
  List<Map<String, dynamic>> _locationSearchResults = [];
  bool _isSearchingLocation = false;
  bool _isFetchingLocation = false;
  Timer? _locationDebounce;

  bool _isSaving = false;
  bool _isLoading = true;
  Map<String, dynamic> _rawData = {};

  // Service category chips
  final List<String> _allCategories = ['Studios', 'Equipment', 'Manpower'];
  final List<String> _selectedCategories = [];
  
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickAndUploadImage(String field) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile == null) return;
      
      setState(() => _isLoading = true);
      
      final bytes = await pickedFile.readAsBytes();
      final url = await UploadService().uploadImageBytes(bytes, pickedFile.name);
      
      setState(() {
        _rawData[field] = url;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  void _onLocationSearchChanged(String query) {
    if (_locationDebounce?.isActive ?? false) _locationDebounce!.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _locationSearchResults.clear();
        _isSearchingLocation = false;
      });
      return;
    }

    _locationDebounce = Timer(const Duration(milliseconds: 600), () async {
      setState(() => _isSearchingLocation = true);
      try {
        final results = await LocationService().searchPlaces(query);
        if (mounted) {
          setState(() {
            _locationSearchResults = results;
          });
        }
      } catch (e) {
        debugPrint(e.toString());
      } finally {
        if (mounted) setState(() => _isSearchingLocation = false);
      }
    });
  }

  Future<void> _selectLocationResult(Map<String, dynamic> loc) async {
    setState(() => _isSearchingLocation = true);
    try {
      final details = await LocationService().getPlaceDetails(loc['place_id'], loc['address']);
      if (mounted) {
        setState(() {
          _locationCtrl.text = details['address'];
          _rawData['location'] = details;
          _locationSearchCtrl.clear();
          _locationSearchResults.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationCtrl.text = loc['address'];
          _rawData['location'] = loc;
          _locationSearchCtrl.clear();
          _locationSearchResults.clear();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSearchingLocation = false);
        FocusScope.of(context).unfocus();
      }
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      final position = await LocationService().getCurrentPosition();
      final locationData = await LocationService().reverseGeocode(
        position.latitude,
        position.longitude,
      );
      setState(() {
        _rawData['location'] = locationData;
        _locationCtrl.text = locationData['address'];
        _locationSearchCtrl.clear();
        _locationSearchResults.clear();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('📍 Location updated successfully'), backgroundColor: kPrimaryColor),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isFetchingLocation = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _websiteCtrl = TextEditingController();
    _locationCtrl = TextEditingController();
    _locationSearchCtrl = TextEditingController();
    _loadVendorData();
  }

  Future<void> _loadVendorData() async {
    try {
      // Use passed vendor first, then fetch fresh from API
      if (widget.vendor != null) {
        _populateFromVendor(widget.vendor!);
      }
      // Always fetch latest from API
      final data = await VendorService().getCurrentVendor();
      if (mounted) {
        setState(() {
          _rawData = data;
          final v = VendorModel.fromJson(data);
          _populateFromVendor(v);
          // Parse service types
          _selectedCategories.clear();
          final types = data['serviceTypes'] as List<dynamic>? ??
              data['service_types'] as List<dynamic>? ?? [];
          for (final t in types) {
            final s = t.toString();
            if (_allCategories.contains(s)) _selectedCategories.add(s);
          }
        });
      }
    } catch (e) {
      debugPrint('BusinessProfile load error: $e');
      if (widget.vendor != null && mounted) {
        _populateFromVendor(widget.vendor!);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _populateFromVendor(VendorModel v) {
    _nameCtrl.text = v.contactPerson ?? v.companyName ?? '';
    _phoneCtrl.text = v.phone ?? '';
    _emailCtrl.text = v.email ?? '';
    _websiteCtrl.text = _rawData['website'] as String? ?? '';
    final loc = _rawData['location'] as Map<String, dynamic>?;
    _locationCtrl.text = loc?['displayName'] as String? ??
        _rawData['address'] as String? ?? '';
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await VendorService().saveBusinessDetails({
        'contactPerson': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'website': _websiteCtrl.text.trim(),
        'serviceTypes': _selectedCategories,
        'location': _rawData['location'] ?? {'displayName': _locationCtrl.text.trim()},
        'profilePhoto': _rawData['profilePhoto'],
        'coverPhoto': _rawData['coverPhoto'],
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Profile saved successfully!',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ]),
            backgroundColor: kSuccessColor,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
            backgroundColor: Colors.red.shade500,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _websiteCtrl.dispose();
    _locationCtrl.dispose();
    _locationSearchCtrl.dispose();
    _locationDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initials = _nameCtrl.text.isNotEmpty
        ? _nameCtrl.text.trim().substring(0, 2).toUpperCase()
        : 'VP';

    return Scaffold(
      backgroundColor: kBgColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
          : Column(
              children: [
                // ── App Bar ──────────────────────────────────────────────────
                _buildAppBar(context),

                // ── Scrollable Content ────────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Cover photo area
                          _buildCoverSection(initials, _rawData['profilePhoto'] as String? ?? _rawData['profile_photo'] as String? ?? widget.vendor?.profilePhoto),

                          const SizedBox(height: 24),

                          // Business Information
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _sectionTitle('Business Information'),
                                const SizedBox(height: 16),

                                _label('BUSINESS NAME'),
                                const SizedBox(height: 6),
                                _buildTextField(
                                  controller: _nameCtrl,
                                  hint: 'Your business name',
                                  validator: (v) => (v == null || v.isEmpty)
                                      ? 'Required'
                                      : null,
                                ),

                                const SizedBox(height: 16),
                                _label('CONTACT NUMBER'),
                                const SizedBox(height: 6),
                                _buildTextField(
                                  controller: _phoneCtrl,
                                  hint: '+91 XXXXX XXXXX',
                                  keyboardType: TextInputType.phone,
                                ),

                                const SizedBox(height: 16),
                                _label('EMAIL ADDRESS'),
                                const SizedBox(height: 6),
                                _buildTextField(
                                  controller: _emailCtrl,
                                  hint: 'you@example.com',
                                  keyboardType: TextInputType.emailAddress,
                                ),

                                const SizedBox(height: 16),
                                _label('WEBSITE / SOCIAL'),
                                const SizedBox(height: 6),
                                _buildTextField(
                                  controller: _websiteCtrl,
                                  hint: 'yourwebsite.com/handle',
                                ),

                                const SizedBox(height: 28),

                                // Service Categories
                                _sectionTitle('Service Categories'),
                                const SizedBox(height: 12),
                                _buildCategoryChips(),

                                const SizedBox(height: 28),

                                // Location
                                _sectionTitle('Location'),
                                const SizedBox(height: 12),
                                _buildLocationBox(),

                                const SizedBox(height: 32),

                                // Save Button
                                _buildSaveButton(),

                                const SizedBox(height: 32),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: kBgColor,
          border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kSurfaceColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 16, color: kTextPrimary),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Business Profile',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: kTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverSection(String initials, String? profilePhotoUrl) {
    final coverPhotoUrl = _rawData['coverPhoto'] as String? ?? _rawData['cover_photo'] as String?;
    return SizedBox(
      height: 185,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Cover photo
          Container(
            height: 130,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: coverPhotoUrl == null ? const LinearGradient(
                colors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ) : null,
              image: coverPhotoUrl != null ? DecorationImage(
                image: NetworkImage(coverPhotoUrl),
                fit: BoxFit.cover,
              ) : null,
            ),
            child: Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _buildChipButton(
                  icon: Icons.camera_alt_rounded,
                  label: 'Change Cover',
                  onTap: () => _pickAndUploadImage('coverPhoto'),
                ),
              ),
            ),
          ),

          // Profile circle + labels + Change button
          Positioned(
            top: 80,
            left: 20,
            right: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: kPrimaryColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    image: profilePhotoUrl != null && profilePhotoUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(profilePhotoUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: profilePhotoUrl != null && profilePhotoUrl.isNotEmpty
                      ? null
                      : Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        'Profile Photo',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: kTextPrimary,
                        ),
                      ),
                      const Text(
                        'Visible to all customers',
                        style: TextStyle(fontSize: 11, color: kTextSecondary),
                      ),
                    ],
                  ),
                ),
                _buildChipButton(
                  icon: null,
                  label: 'Change',
                  onTap: () => _pickAndUploadImage('profilePhoto'),
                  small: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChipButton({
    IconData? icon,
    required String label,
    required VoidCallback onTap,
    bool small = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: small ? 10 : 12, vertical: small ? 5 : 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: kPrimaryColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: small ? 11 : 12,
                fontWeight: FontWeight.w700,
                color: kPrimaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: kTextPrimary,
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: kTextSecondary,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: kSurfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kBorderColor),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        style: const TextStyle(
            fontSize: 14, fontWeight: FontWeight.w500, color: kTextPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: kTextHint, fontSize: 14),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
          ),
          errorBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _allCategories.map((cat) {
        final isSelected = _selectedCategories.contains(cat);
        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedCategories.remove(cat);
              } else {
                _selectedCategories.add(cat);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: isSelected ? kPrimaryLight : kSurfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? kPrimaryBorder : kBorderColor,
                width: 1.5,
              ),
            ),
            child: Text(
              cat,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? kPrimaryColor : kTextSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLocationBox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search bar
        Container(
          decoration: BoxDecoration(
            color: kSurfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kBorderColor),
          ),
          child: TextField(
            controller: _locationSearchCtrl,
            onChanged: _onLocationSearchChanged,
            style: const TextStyle(fontSize: 14, color: kTextPrimary),
            decoration: InputDecoration(
              hintText: 'Search area, city, or landmark...',
              hintStyle: const TextStyle(color: kTextHint, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: kTextHint),
              suffixIcon: _isSearchingLocation
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: kPrimaryColor),
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Search Results
        if (_locationSearchResults.isNotEmpty) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorderColor),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _locationSearchResults.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final loc = _locationSearchResults[index];
                return ListTile(
                  leading: const Icon(Icons.location_on_outlined, color: kTextSecondary, size: 20),
                  title: Text(loc['address'], style: const TextStyle(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => _selectLocationResult(loc),
                );
              },
            ),
          ),
        ],

        // Current Location Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isFetchingLocation ? null : _useCurrentLocation,
            icon: _isFetchingLocation
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kPrimaryColor))
              : const Icon(Icons.near_me_outlined, size: 20, color: kPrimaryColor),
            label: Text(
              _isFetchingLocation ? 'Fetching location...' : 'Use Current Location',
              style: const TextStyle(color: kPrimaryColor, fontWeight: FontWeight.w700, fontSize: 14),
            ),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: const Color(0xFFF7EFFF),
              foregroundColor: kPrimaryColor,
              shadowColor: Colors.transparent,
              side: const BorderSide(color: Color(0xFFEADBFF), width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Selected location display
        if (_rawData['location'] != null || _locationCtrl.text.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kPrimaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kPrimaryBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: kPrimaryColor, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _locationCtrl.text.isNotEmpty ? _locationCtrl.text : (_rawData['location']?['address'] ?? _rawData['location']?['displayName'] ?? ''),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kTextPrimary),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveChanges,
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : const Text(
                'Save Changes',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}
