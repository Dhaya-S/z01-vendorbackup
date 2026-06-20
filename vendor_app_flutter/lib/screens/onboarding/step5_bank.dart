import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../widgets/onboarding_widgets.dart';

/// Step 5 of 7 — Bank & Payout Details
class Step5Screen extends StatefulWidget {
  final bool isEditing;
  const Step5Screen({super.key, this.isEditing = false});

  @override
  State<Step5Screen> createState() => _Step5ScreenState();
}

class _Step5ScreenState extends State<Step5Screen> {
  final _formKey = GlobalKey<FormState>();
  final _holderCtrl = TextEditingController();
  final _bankCtrl = TextEditingController();
  final _accountCtrl = TextEditingController();
  final _confirmAccountCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  bool _isLoading = false;
  bool _obscureAccount = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    try {
      final vendor = await VendorService().getCurrentVendor();
      final bank = vendor['bankDetails'] as Map<String, dynamic>?;
      if (bank != null && mounted) {
        setState(() {
          _holderCtrl.text = bank['account_holder_name'] ?? '';
          _bankCtrl.text = bank['bank_name'] ?? '';
          _accountCtrl.text = bank['account_number'] ?? '';
          _ifscCtrl.text = bank['ifsc_code'] ?? '';
          _upiCtrl.text = bank['upi_id'] ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_accountCtrl.text != _confirmAccountCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account numbers do not match'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await VendorService().saveBankDetails({
        'holderName':    _holderCtrl.text.trim(),
        'bankName':      _bankCtrl.text.trim(),
        'accountNumber': _accountCtrl.text.trim(),
        'ifscCode':      _ifscCtrl.text.trim(),
        'upiId':         _upiCtrl.text.trim(),
      });
      await VendorService().updateOnboardingStatus(6);

      if (!mounted) return;
      if (widget.isEditing) {
        context.go('/onboarding/step-7');
      } else {
        context.go('/onboarding/step-6');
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
  void dispose() {
    _holderCtrl.dispose();
    _bankCtrl.dispose();
    _accountCtrl.dispose();
    _confirmAccountCtrl.dispose();
    _ifscCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleBack() async {
    if (_holderCtrl.text.isNotEmpty || _bankCtrl.text.isNotEmpty || _accountCtrl.text.isNotEmpty) {
      try {
        await VendorService().saveBankDetails({
          if (_holderCtrl.text.isNotEmpty) 'holderName': _holderCtrl.text.trim(),
          if (_bankCtrl.text.isNotEmpty) 'bankName': _bankCtrl.text.trim(),
          if (_accountCtrl.text.isNotEmpty) 'accountNumber': _accountCtrl.text.trim(),
          if (_ifscCtrl.text.isNotEmpty) 'ifscCode': _ifscCtrl.text.trim(),
          if (_upiCtrl.text.isNotEmpty) 'upiId': _upiCtrl.text.trim(),
        });
      } catch (_) {}
    }
    if (mounted) context.go('/onboarding/step-4');
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      currentStep: 5,
      totalSteps: 7,
      stepLabel: 'BANK',
      title: 'Bank & Payout Details',
      subtitle: 'Add your payout information to receive earnings securely.',
      onBack: _handleBack,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Secure banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: kSuccessLight,
                borderRadius: BorderRadius.circular(kRadiusSm),
                border: Border.all(color: const Color(0xFF6EE7B7)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_rounded,
                      size: 16, color: kSuccessColor),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Secure: Your payout details are encrypted and securely stored.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF065F46),
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // BANK ACCOUNT DETAILS
            _SectionLabel(label: 'BANK ACCOUNT DETAILS'),
            const SizedBox(height: 14),

            OnboardingField(
              label: 'Account Holder Name',
              hint: 'Arjun Sharma',
              controller: _holderCtrl,
              prefix: const Icon(Icons.person_outline_rounded,
                  size: 18, color: kTextHint),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),

            OnboardingField(
              label: 'Bank Name',
              hint: 'State Bank of India',
              controller: _bankCtrl,
              prefix: const Icon(Icons.account_balance_outlined,
                  size: 18, color: kTextHint),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),

            // Account Number (masked)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Account Number',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _accountCtrl,
                  obscureText: _obscureAccount,
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                  style: const TextStyle(
                      fontSize: 14,
                      color: kTextPrimary,
                      fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    hintText: 'Enter account number',
                    hintStyle:
                        const TextStyle(color: kTextHint, fontSize: 14),
                    filled: true,
                    fillColor: kSurfaceColor,
                    prefixIcon: const Icon(Icons.tag_rounded,
                        size: 18, color: kTextHint),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureAccount
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: kTextSecondary,
                      ),
                      onPressed: () => setState(
                          () => _obscureAccount = !_obscureAccount),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide: const BorderSide(color: kBorderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide: const BorderSide(color: kBorderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide: const BorderSide(
                          color: kPrimaryColor, width: 1.5),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide:
                          const BorderSide(color: Color(0xFFEF4444)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Confirm Account Number
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Confirm Account Number',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _confirmAccountCtrl,
                  obscureText: _obscureConfirm,
                  keyboardType: TextInputType.number,
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  style: const TextStyle(
                      fontSize: 14,
                      color: kTextPrimary,
                      fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    hintText: 'Re-enter account number',
                    hintStyle:
                        const TextStyle(color: kTextHint, fontSize: 14),
                    filled: true,
                    fillColor: kSurfaceColor,
                    prefixIcon: const Icon(Icons.tag_rounded,
                        size: 18, color: kTextHint),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: kTextSecondary,
                      ),
                      onPressed: () => setState(
                          () => _obscureConfirm = !_obscureConfirm),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide: const BorderSide(color: kBorderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide: const BorderSide(color: kBorderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide: const BorderSide(
                          color: kPrimaryColor, width: 1.5),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(kRadiusSm),
                      borderSide:
                          const BorderSide(color: Color(0xFFEF4444)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            OnboardingField(
              label: 'IFSC Code',
              hint: 'SBIN0001234',
              controller: _ifscCtrl,
              prefix: const Icon(Icons.credit_card_rounded,
                  size: 18, color: kTextHint),
              validator: (v) =>
                  v != null && v.length >= 8 ? null : 'Enter valid IFSC',
            ),
            const SizedBox(height: 24),

            // UPI DETAILS
            _SectionLabel(label: 'UPI DETAILS'),
            const SizedBox(height: 14),

            OnboardingField(
              label: 'UPI ID (Optional)',
              hint: 'yourname@upi',
              controller: _upiCtrl,
              prefix: const Icon(Icons.alternate_email_rounded,
                  size: 18, color: kTextHint),
            ),
            const SizedBox(height: 20),

            // Payout info notes
            _PayoutNote(
              icon: Icons.schedule_outlined,
              text:
                  'Payouts are processed within 3–5 business days after booking completion.',
            ),
            const SizedBox(height: 8),
            _PayoutNote(
              icon: Icons.info_outline_rounded,
              text:
                  'Your first transfer may take up to 7 days as part of bank verification.',
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomButton: OnboardingButton(
        label: widget.isEditing ? 'Save & Return' : 'Save & Continue',
        onPressed: _handleSave,
        isLoading: _isLoading,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: kTextSecondary,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _PayoutNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const _PayoutNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: kPrimaryColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: kTextSecondary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
