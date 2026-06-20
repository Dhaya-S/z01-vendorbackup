import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/auth_service.dart';
import '../../widgets/onboarding_widgets.dart';

/// Step 7 of 7 — Review & Submit
class Step7Screen extends StatefulWidget {
  const Step7Screen({super.key});

  @override
  State<Step7Screen> createState() => _Step7ScreenState();
}

class _Step7ScreenState extends State<Step7Screen> {
  Map<String, dynamic>? _vendorData;
  bool _isLoading = false;
  bool _isFetching = true;

  @override
  void initState() {
    super.initState();
    _loadVendor();
  }

  Future<void> _loadVendor() async {
    try {
      final data = await VendorService().getCurrentVendor();
      if (mounted) setState(() => _vendorData = data);
    } catch (_) {}
    finally {
      if (mounted) setState(() => _isFetching = false);
    }
  }

  Future<void> _handleSubmit() async {
    setState(() => _isLoading = true);
    try {
      await VendorService().updateOnboardingStatus(7, status: 'Completed');
      await AuthService()
          .updateUser({'currentStep': 7, 'onboardingStatus': 'Completed'});
      if (!mounted) return;
      context.go('/onboarding/success');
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
    final v = _vendorData;

    return Scaffold(
      backgroundColor: kBgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Custom header (no OnboardingScaffold — no scrollable padding needed)
            Padding(
              padding: const EdgeInsets.fromLTRB(kPadding, 16, kPadding, 0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => context.go('/onboarding/step-6'),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: kSurfaceColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: kTextPrimary,
                          ),
                        ),
                      ),
                      const Text(
                        '7 of 7',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: kTextSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Review & Submit',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: kTextPrimary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Please review your details before submission.',
                              style: TextStyle(
                                  fontSize: 13, color: kTextSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Scrollable content
            Expanded(
              child: _isFetching
                  ? const Center(
                      child: CircularProgressIndicator(color: kPrimaryColor))
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: kPadding),
                      children: [
                        // SERVICES OFFERED
                        _ReviewSection(
                          title: 'SERVICES OFFERED',
                          onEdit: () => context.go('/onboarding/step-1?edit=true'),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: kPrimaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.business_rounded,
                                    size: 16, color: kPrimaryColor),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  (v?['service_types'] as List<dynamic>?)
                                          ?.join(', ') ??
                                      '—',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: kTextPrimary),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: kSuccessLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Active',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: kSuccessColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // PROFILE INFORMATION
                        _ReviewSection(
                          title: 'PROFILE INFORMATION',
                          onEdit: () => context.go('/onboarding/step-2?edit=true'),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: kPrimaryLight,
                                backgroundImage:
                                    v?['profile_photo'] != null
                                        ? NetworkImage(
                                            v!['profile_photo'] as String)
                                        : null,
                                child: v?['profile_photo'] == null
                                    ? const Icon(Icons.person_rounded,
                                        size: 22, color: kPrimaryColor)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    v?['contact_person'] ?? '—',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: kTextPrimary,
                                    ),
                                  ),
                                  _ReviewDataRow(
                                      label: 'Email',
                                      value: v?['email'] ?? '—'),
                                  _ReviewDataRow(
                                      label: 'Phone',
                                      value: v?['phone'] ?? '—'),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // LOCATION
                        _ReviewSection(
                          title: 'LOCATION',
                          onEdit: () => context.go('/onboarding/step-3?edit=true'),
                          child: Text(
                            (v?['location'] as Map<String, dynamic>?)?[
                                    'address'] ??
                                'No location selected',
                            style: const TextStyle(
                              fontSize: 13,
                              color: kTextSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // VERIFICATION DOCUMENTS
                        _ReviewSection(
                          title: 'VERIFICATION DOCUMENTS',
                          onEdit: () => context.go('/onboarding/step-4?edit=true'),
                          child: Column(
                            children: [
                              _DocStatusRow(
                                  label: 'Government ID',
                                  uploaded: v?['documents']?['government_id'] !=
                                      null),
                              const SizedBox(height: 8),
                              _DocStatusRow(
                                  label: 'Selfie Verification',
                                  uploaded:
                                      v?['documents']?['selfie'] != null),
                              const SizedBox(height: 8),
                              _DocStatusRow(
                                  label: 'Business Document',
                                  uploaded: v?['documents']
                                          ?['business_registration'] !=
                                      null),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // BANK & PAYOUT
                        _ReviewSection(
                          title: 'BANK & PAYOUT',
                          onEdit: () => context.go('/onboarding/step-5?edit=true'),
                          child: Column(
                            children: [
                              _ReviewDataRow(
                                  label: 'Account Holder',
                                  value: v?['bankDetails']
                                          ?['account_holder_name'] ??
                                      '—'),
                              const SizedBox(height: 4),
                              _ReviewDataRow(
                                  label: 'Bank Name',
                                  value:
                                      v?['bankDetails']?['bank_name'] ?? '—'),
                              const SizedBox(height: 4),
                              _ReviewDataRow(
                                  label: 'Account Number',
                                  value: v?['bankDetails']?['account_number'] !=
                                          null
                                      ? '•••• ${(v?['bankDetails']?['account_number'] as String).length > 4 ? (v?['bankDetails']?['account_number'] as String).substring((v?['bankDetails']?['account_number'] as String).length - 4) : '—'}'
                                      : '—'),
                              const SizedBox(height: 4),
                              _ReviewDataRow(
                                  label: 'IFSC Code',
                                  value: v?['bankDetails']?['ifsc_code'] ?? '—'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // TERMS ACCEPTANCE
                        _ReviewSection(
                          title: 'TERMS ACCEPTANCE',
                          onEdit: () => context.go('/onboarding/step-6?edit=true'),
                          child: Column(
                            children: [
                              _DocStatusRow(
                                  label: 'Terms & Conditions',
                                  uploaded: true,
                                  pendingLabel: 'Accepted'),
                              const SizedBox(height: 8),
                              _DocStatusRow(
                                  label: 'Provider Policies',
                                  uploaded: true,
                                  pendingLabel: 'Accepted'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // What happens next
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: kPrimaryLight,
                            borderRadius: BorderRadius.circular(kRadius),
                            border: Border.all(color: kPrimaryBorder),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  size: 18, color: kPrimaryColor),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'What happens next?',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: kPrimaryColor,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Your account will be reviewed within 24-48 hours. You\'ll receive an email and SMS notification once your provider account is approved and live.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: kPrimaryMid,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
            ),

            // Bottom submit button
            Container(
              padding: const EdgeInsets.fromLTRB(kPadding, 16, kPadding, 24),
              decoration: BoxDecoration(
                color: kBgColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: OnboardingButton(
                label: 'Submit for Review',
                onPressed: _handleSubmit,
                isLoading: _isLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  final String title;
  final VoidCallback onEdit;
  final Widget child;

  const _ReviewSection({
    required this.title,
    required this.onEdit,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurfaceColor,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: kBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kTextSecondary,
                  letterSpacing: 0.6,
                ),
              ),
              GestureDetector(
                onTap: onEdit,
                child: const Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 13, color: kPrimaryColor),
                    SizedBox(width: 4),
                    Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 12,
                        color: kPrimaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ReviewDataRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewDataRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label:  ',
          style: const TextStyle(fontSize: 12, color: kTextSecondary),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: kTextPrimary,
          ),
        ),
      ],
    );
  }
}

class _DocStatusRow extends StatelessWidget {
  final String label;
  final bool uploaded;
  final String? pendingLabel;

  const _DocStatusRow({
    required this.label,
    required this.uploaded,
    this.pendingLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13, color: kTextPrimary)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: uploaded ? kSuccessLight : kWarningLight,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            uploaded ? (pendingLabel ?? 'Uploaded') : 'Pending',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: uploaded ? kSuccessColor : kWarningColor,
            ),
          ),
        ),
      ],
    );
  }
}
