import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/location_service.dart';
import '../../widgets/onboarding_widgets.dart';

/// Step 3 of 7 — Set Your Location
class Step3Screen extends StatefulWidget {
  final bool isEditing;
  const Step3Screen({super.key, this.isEditing = false});

  @override
  State<Step3Screen> createState() => _Step3ScreenState();
}

class _Step3ScreenState extends State<Step3Screen> {
  final _searchCtrl = TextEditingController();
  Map<String, dynamic>? _selectedLocation;
  bool _isLoading = false;
  bool _isSearching = false;
  List<Map<String, dynamic>> _searchResults = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    try {
      final vendor = await VendorService().getCurrentVendor();
      final loc = vendor['location'] as Map<String, dynamic>?;
      if (loc != null && mounted) {
        setState(() {
          _selectedLocation = loc;
          _searchCtrl.text = loc['address'] ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isLoading = true);
    try {
      final position = await LocationService().getCurrentPosition();
      final locationData = await LocationService().reverseGeocode(
        position.latitude,
        position.longitude,
      );
      setState(() {
        _selectedLocation = locationData;
        _searchCtrl.text = locationData['address'];
        _searchResults.clear();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📍 Location updated successfully'),
            backgroundColor: kPrimaryColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception:', '').trim()),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults.clear();
        _isSearching = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 600), () async {
      setState(() => _isSearching = true);
      try {
        final results = await LocationService().searchPlaces(query);
        if (mounted) {
          setState(() {
            _searchResults = results;
          });
        }
      } catch (e) {
        debugPrint(e.toString());
      } finally {
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  Future<void> _selectResult(Map<String, dynamic> loc) async {
    setState(() => _isSearching = true);
    try {
      final details = await LocationService().getPlaceDetails(loc['place_id'], loc['address']);
      if (mounted) {
        setState(() {
          _searchCtrl.text = details['address'];
          _selectedLocation = details;
          _searchResults.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _searchCtrl.text = loc['address'];
          _selectedLocation = loc;
          _searchResults.clear();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
          _isLoading = false;
        });
        FocusScope.of(context).unfocus();
      }
    }
  }

  Future<void> _handleConfirm() async {
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please search or select a location'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await VendorService().saveBusinessDetails({
        'location': {
          'address': _selectedLocation!['address'],
          'lat': _selectedLocation!['lat'],
          'lng': _selectedLocation!['lng'],
        },
      });
      await VendorService().updateOnboardingStatus(4);

      if (!mounted) return;
      if (widget.isEditing) {
        context.go('/onboarding/step-7');
      } else {
        context.go('/onboarding/step-4');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception:', '').trim()),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleBack() async {
    if (_selectedLocation != null) {
      // Auto-save silently
      try {
        await VendorService().saveBusinessDetails({
          'location': {
            'address': _selectedLocation!['address'],
            'lat': _selectedLocation!['lat'],
            'lng': _selectedLocation!['lng'],
          },
        });
      } catch (_) {}
    }
    if (mounted) context.go('/onboarding/step-2');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget _buildMapPreview() {
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      return GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(_selectedLocation!['lat'], _selectedLocation!['lng']),
          zoom: 15.0,
        ),
        markers: {
          Marker(
            markerId: const MarkerId('selected_loc'),
            position: LatLng(_selectedLocation!['lat'], _selectedLocation!['lng']),
          )
        },
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        scrollGesturesEnabled: true,
        zoomGesturesEnabled: true,
      );
    }
    
    return Image.network(
      'https://maps.googleapis.com/maps/api/staticmap?center=${_selectedLocation!['lat']},${_selectedLocation!['lng']}&zoom=15&size=600x300&maptype=roadmap&markers=color:red%7C${_selectedLocation!['lat']},${_selectedLocation!['lng']}&key=${LocationService.googleApiKey}',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        color: kSurfaceColor,
        alignment: Alignment.center,
        child: const Icon(Icons.map_rounded, color: kTextHint, size: 40),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      currentStep: 3,
      totalSteps: 6,
      stepLabel: 'LOCATION',
      title: 'Set Your Location',
      subtitle: 'This helps users discover your services nearby.',
      onBack: _handleBack,
      body: Column(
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
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              style: const TextStyle(fontSize: 14, color: kTextPrimary),
              decoration: InputDecoration(
                hintText: 'Search area, city, or landmark...',
                hintStyle: const TextStyle(color: kTextHint, fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: kTextHint),
                suffixIcon: _isSearching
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
          const SizedBox(height: 16),

          // Use Current Location button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _useCurrentLocation,
              icon: _isLoading 
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kPrimaryColor))
                : const Icon(Icons.near_me_outlined, size: 20, color: kPrimaryColor),
              label: Text(
                _isLoading ? 'Fetching location...' : 'Use Current Location',
                style: const TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: const Color(0xFFF7EFFF),
                foregroundColor: kPrimaryColor,
                shadowColor: Colors.transparent,
                side: const BorderSide(color: Color(0xFFEADBFF), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Search Results
          if (_searchResults.length > 0) ...[
            const Text(
              'SUGGESTED PLACES',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: kTextSecondary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _searchResults.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final loc = _searchResults[index];
                final parts = loc['address'].split(',');
                final title = parts.isNotEmpty ? parts[0].trim() : loc['address'];
                final subtitle = parts.length > 1 ? parts.skip(1).take(2).join(' · ').trim() : '';

                return InkWell(
                  onTap: () => _selectResult(loc),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kBorderColor.withOpacity(0.5)),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F5F8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.location_on_outlined, color: kTextSecondary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle,
                                  style: const TextStyle(fontSize: 11, color: kTextSecondary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ]
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right_rounded, color: kTextHint, size: 20),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],

          // Map Preview Section
          const Text(
            'MAP PREVIEW',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: kTextSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          if (_selectedLocation == null || _selectedLocation!['lat'] == null || _selectedLocation!['lng'] == null)
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF6F5F8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.5,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    padding: const EdgeInsets.all(12),
                    itemCount: 9,
                    itemBuilder: (context, index) => Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFEADBFF).withOpacity(0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const Icon(Icons.location_on, color: Color(0xFFC7B1E3), size: 48),
                  Positioned(
                    bottom: 24,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: const Text(
                        'Search or select a location to preview',
                        style: TextStyle(fontSize: 12, color: kTextSecondary, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kBorderColor),
                color: kSurfaceColor,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                    child: SizedBox(
                      height: 200,
                      child: _buildMapPreview(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, color: kPrimaryColor, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (_selectedLocation!['address'] ?? _selectedLocation!['displayName'] ?? '').split(',')[0],
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Lat: ${(_selectedLocation!['lat'] as num).toStringAsFixed(4)}, Lng: ${(_selectedLocation!['lng'] as num).toStringAsFixed(4)}',
                                style: const TextStyle(fontSize: 12, color: kTextSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          
          const SizedBox(height: 32),
        ],
      ),
      bottomButton: OnboardingButton(
        label: widget.isEditing ? 'Save & Return' : 'Confirm Location',
        onPressed: _handleConfirm,
        isLoading: _isLoading,
        enabled: _selectedLocation != null && !_isLoading,
      ),
    );
  }
}
