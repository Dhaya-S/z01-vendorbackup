import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/auth_service.dart';
import '../../widgets/onboarding_widgets.dart';

/// Step 1 of 7 — Choose Services You Offer
class Step1Screen extends StatefulWidget {
  final bool isEditing;
  const Step1Screen({super.key, this.isEditing = false});

  @override
  State<Step1Screen> createState() => _Step1ScreenState();
}

class _Step1ScreenState extends State<Step1Screen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    try {
      final vendor = await VendorService().getCurrentVendor();
      final types = vendor['service_types'] as List<dynamic>?;
      if (types != null && types.isNotEmpty && mounted) {
        setState(() {
          for (var s in _services) {
            if (types.contains(s['id'])) {
              s['selected'] = true;
            }
          }
        });
      }
    } catch (_) {}
  }


  final List<Map<String, dynamic>> _services = [
    {
      'id': 'Studios',
      'title': 'Studios',
      'description': 'List and manage creative studio spaces.',
      'icon': Icons.web_asset_rounded,
      'selected': false,
    },
    {
      'id': 'Equipment',
      'title': 'Equipment',
      'description':
          'Rent out cameras, lighting, audio gear, and production equipment.',
      'icon': Icons.camera_alt_rounded,
      'selected': false,
    },
    {
      'id': 'Manpower',
      'title': 'Manpower',
      'description':
          'Offer photography, videography, editing, and creative services.',
      'icon': Icons.people_alt_rounded,
      'selected': false,
    },
  ];

  List<String> get _selectedIds => _services
      .where((s) => s['selected'] == true)
      .map((s) => s['id'] as String)
      .toList();

  Future<void> _handleContinue() async {
    if (_selectedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one service'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await VendorService().saveBusinessDetails({'serviceTypes': _selectedIds});
      await VendorService().updateOnboardingStatus(2);
      if (!mounted) return;
      if (widget.isEditing) {
        context.go('/onboarding/step-7');
      } else {
        context.go('/onboarding/step-2');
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

  @override
  Widget build(BuildContext context) {
    final selected = _selectedIds;
    // Explicitly defining the colors from the screenshot
    const kDarkPurple = Color(0xFF6B21A8); // Equivalent to kPrimaryColor but matching exactly
    const kVeryLightPurple = Color(0xFFFDF4FF);
    const kChipLightPurple = Color(0xFFF3E8FF);
    const kTextDark = Color(0xFF1E1B4B);

    return OnboardingScaffold(
      currentStep: 1,
      totalSteps: 6, // Matching the "Step 1 of 6" text from screenshot
      stepLabel: 'TYPE',
      title: 'Choose Services You Offer',
      subtitle: 'Select one or more services you want to manage on the platform.',
      onBack: () async {
        if (widget.isEditing) {
          context.go('/onboarding/step-7');
        } else {
          // Log out so they don't get redirected back here, then go to login
          await AuthService().logout();
          if (context.mounted) {
            context.go('/');
          }
        }
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: kVeryLightPurple,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_rounded, size: 16, color: kDarkPurple),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Multiple services can be selected',
                    style: TextStyle(
                      fontSize: 13,
                      color: kDarkPurple,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Service cards
          ..._services.map((service) {
            final isSelected = service['selected'] as bool;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    service['selected'] = !isSelected;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: isSelected ? kVeryLightPurple : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? kDarkPurple : Colors.grey.shade300,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Icon container
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: kDarkPurple,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          service['icon'] as IconData,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Text
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service['title'] as String,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: kDarkPurple,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              service['description'] as String,
                              style: const TextStyle(
                                fontSize: 13,
                                color: kDarkPurple,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Checkbox
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isSelected ? kDarkPurple : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isSelected ? kDarkPurple : Colors.grey.shade400,
                            width: 1.5,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check_rounded,
                                size: 16, color: Colors.white)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: 12),

          // Selected services summary box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Services selected',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (selected.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selected
                        .map(
                          (s) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: kChipLightPurple,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 13,
                                color: kDarkPurple,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  const Text(
                    'None',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
      bottomButton: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: selected.isNotEmpty && !_isLoading ? _handleContinue : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: kDarkPurple,
            foregroundColor: Colors.white,
            disabledBackgroundColor: kDarkPurple.withOpacity(0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : Text(
                  widget.isEditing ? 'Save & Return' : 'Continue',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}
