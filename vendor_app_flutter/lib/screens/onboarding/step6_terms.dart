import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/auth_service.dart';
import '../../widgets/onboarding_widgets.dart';

/// Step 6 of 7 — Terms & Conditions
class Step6Screen extends StatefulWidget {
  final bool isEditing;
  const Step6Screen({super.key, this.isEditing = false});

  @override
  State<Step6Screen> createState() => _Step6ScreenState();
}

class _Step6ScreenState extends State<Step6Screen> {
  bool _agreedTerms = false;
  bool _agreedPolicies = false;
  bool _isLoading = false;

  final List<Map<String, dynamic>> _policies = [
    {
      'icon': Icons.event_note_outlined,
      'title': 'Booking & Cancellation Policy',
      'body':
          'Providers must honor all confirmed bookings. Cancellations within 24 hours may attract a penalty fee of 10% of the booking value.',
      'expanded': false,
    },
    {
      'icon': Icons.description_outlined,
      'title': 'Provider Responsibilities',
      'body':
          'Maintain accurate listings, respond within 2 hours, and keep spaces/equipment in professional condition. Ratings directly impact your visibility.',
      'expanded': false,
    },
    {
      'icon': Icons.payments_outlined,
      'title': 'Payment & Commission Terms',
      'body':
          'CreatorSpace retains a 12% platform commission on each completed booking. Payouts are processed within 3–5 business days.',
      'expanded': false,
    },
    {
      'icon': Icons.storefront_outlined,
      'title': 'Marketplace Guidelines',
      'body':
          'Maintain professional conduct, accurate descriptions, and respond to reviews appropriately. Non-compliance may result in listing suspension.',
      'expanded': false,
    },
  ];

  Future<void> _handleContinue() async {
    if (!_agreedTerms || !_agreedPolicies) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to all terms before continuing'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await VendorService().updateOnboardingStatus(7);
      await AuthService().updateUser({'currentStep': 7});

      if (!mounted) return;
      if (widget.isEditing) {
        context.go('/onboarding/step-7');
      } else {
        context.go('/onboarding/step-7');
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
    return OnboardingScaffold(
      currentStep: 6,
      totalSteps: 7,
      stepLabel: 'TERMS',
      title: 'Terms & Conditions',
      subtitle: 'Please review and accept the provider policies before activation.',
      onBack: () => context.go('/onboarding/step-5'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Accordion policy cards
          ..._policies.asMap().entries.map((entry) {
            final i = entry.key;
            final policy = entry.value;
            final isExpanded = policy['expanded'] as bool;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: kSurfaceColor,
                  borderRadius: BorderRadius.circular(kRadius),
                  border: Border.all(color: kBorderColor),
                ),
                child: Column(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(kRadius),
                      onTap: () {
                        setState(() {
                          _policies[i]['expanded'] = !isExpanded;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: kPrimaryLight,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                policy['icon'] as IconData,
                                size: 20,
                                color: kPrimaryColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                policy['title'] as String,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: kTextPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: kTextSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Text(
                          policy['body'] as String,
                          style: const TextStyle(
                            fontSize: 13,
                            color: kTextSecondary,
                            height: 1.6,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 20),

          // Important information
          const Text(
            'IMPORTANT INFORMATION',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: kTextSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          _BulletPoint(
              text: 'Instant booking requires a minimum 2-hour response window.'),
          const SizedBox(height: 8),
          _BulletPoint(
              text:
                  'Provider conduct ratings directly impact listing visibility and search ranking.'),
          const SizedBox(height: 8),
          _BulletPoint(
              text:
                  'Non-compliance with platform policies may result in listing suspension.'),
          const SizedBox(height: 24),

          // YOUR AGREEMENT
          const Text(
            'YOUR AGREEMENT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: kTextSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 14),

          _AgreementCheckbox(
            value: _agreedTerms,
            onChanged: (v) => setState(() => _agreedTerms = v ?? false),
            text:
                'I have read and agree to the Terms & Conditions of the CreatorSpace marketplace.',
          ),
          const SizedBox(height: 12),
          _AgreementCheckbox(
            value: _agreedPolicies,
            onChanged: (v) => setState(() => _agreedPolicies = v ?? false),
            text:
                'I agree to the Provider Policies, including booking, cancellation, and commission terms.',
          ),
          const SizedBox(height: 24),
        ],
      ),
      bottomButton: OnboardingButton(
        label: widget.isEditing ? 'Save & Return' : 'Continue',
        onPressed: _handleContinue,
        isLoading: _isLoading,
        enabled: _agreedTerms && _agreedPolicies,
      ),
    );
  }
}

class _BulletPoint extends StatelessWidget {
  final String text;
  const _BulletPoint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(top: 5),
          decoration: const BoxDecoration(
            color: kPrimaryColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: kTextSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _AgreementCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool?> onChanged;
  final String text;

  const _AgreementCheckbox({
    required this.value,
    required this.onChanged,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: value ? kPrimaryLight : kSurfaceColor,
        borderRadius: BorderRadius.circular(kRadiusSm),
        border: Border.all(
          color: value ? kPrimaryBorder : kBorderColor,
          width: value ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(
                color: value ? kPrimaryColor : Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: value ? kPrimaryColor : kBorderColor,
                  width: 2,
                ),
              ),
              child: value
                  ? const Icon(Icons.check_rounded,
                      size: 13, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: value ? kPrimaryColor : kTextSecondary,
                height: 1.5,
                fontWeight: value ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
