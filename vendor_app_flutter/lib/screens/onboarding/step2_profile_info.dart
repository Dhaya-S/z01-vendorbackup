import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/upload_service.dart';
import '../../widgets/onboarding_widgets.dart';

/// Step 2 of 7 — Profile Information
class Step2Screen extends StatefulWidget {
  final bool isEditing;
  const Step2Screen({super.key, this.isEditing = false});

  @override
  State<Step2Screen> createState() => _Step2ScreenState();
}

class _Step2ScreenState extends State<Step2Screen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  XFile? _pickedProfilePhoto;
  String? _profilePhotoPath;
  String? _profilePhotoUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    try {
      final vendor = await VendorService().getCurrentVendor();
      if (mounted) {
        setState(() {
          _nameCtrl.text = vendor['contact_person'] ?? '';
          _brandCtrl.text = vendor['company_name'] ?? '';
          _emailCtrl.text = vendor['email'] ?? '';
          _phoneCtrl.text = vendor['phone'] ?? '';
          _bioCtrl.text = vendor['bio'] ?? '';
          _profilePhotoUrl = vendor['profile_photo'] as String?;
        });
      }
    } catch (_) {}
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() {
          _pickedProfilePhoto = pickedFile;
          _profilePhotoPath = pickedFile.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to pick image: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  Future<void> _handleContinue() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      String? photoUrl = _profilePhotoUrl;
      if (_pickedProfilePhoto != null) {
        if (kIsWeb) {
          final bytes = await _pickedProfilePhoto!.readAsBytes();
          photoUrl = await UploadService().uploadImageBytes(bytes, _pickedProfilePhoto!.name);
        } else {
          photoUrl = await UploadService().uploadImage(_pickedProfilePhoto!.path);
        }
      }

      await VendorService().saveBusinessDetails({
        'contactPerson': _nameCtrl.text.trim(),
        'companyName': _brandCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        if (photoUrl != null) 'profilePhoto': photoUrl,
      });
      await VendorService().updateOnboardingStatus(3);

      if (!mounted) return;
      if (widget.isEditing) {
        context.go('/onboarding/step-7');
      } else {
        context.go('/onboarding/step-3');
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
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleBack() async {
    // Auto-save silently if at least the form is somewhat filled
    if (_nameCtrl.text.isNotEmpty || _brandCtrl.text.isNotEmpty) {
      try {
        await VendorService().saveBusinessDetails({
          if (_nameCtrl.text.isNotEmpty) 'contactPerson': _nameCtrl.text.trim(),
          if (_brandCtrl.text.isNotEmpty) 'companyName': _brandCtrl.text.trim(),
          if (_emailCtrl.text.isNotEmpty) 'email': _emailCtrl.text.trim(),
          if (_phoneCtrl.text.isNotEmpty) 'phone': _phoneCtrl.text.trim(),
          if (_bioCtrl.text.isNotEmpty) 'bio': _bioCtrl.text.trim(),
        });
      } catch (_) {}
    }
    if (mounted) context.go('/onboarding/step-1');
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      currentStep: 2,
      totalSteps: 7,
      stepLabel: 'PROFILE',
      title: 'Profile Information',
      subtitle: 'Set up your provider profile to get discovered.',
      onBack: _handleBack,
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // Profile photo
            Center(
              child: GestureDetector(
                onTap: _pickPhoto,
                child: Stack(
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: kPrimaryLight,
                        shape: BoxShape.circle,
                        border: Border.all(color: kPrimaryBorder, width: 2),
                        image: _profilePhotoPath != null
                            ? DecorationImage(
                                image: kIsWeb 
                                    ? NetworkImage(_profilePhotoPath!) as ImageProvider
                                    : FileImage(File(_profilePhotoPath!)) as ImageProvider,
                                fit: BoxFit.cover,
                              )
                            : _profilePhotoUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(_profilePhotoUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                      ),
                      child: (_profilePhotoUrl == null && _profilePhotoPath == null)
                          ? Icon(Icons.person_rounded,
                              size: 40, color: kPrimaryMid)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: kPrimaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.add_rounded,
                            size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text(
                'Tap to upload profile photo',
                style: TextStyle(fontSize: 12, color: kTextSecondary),
              ),
            ),
            const SizedBox(height: 24),

            // Full Name
            OnboardingField(
              label: 'Full Name',
              hint: 'Arjun Sharma',
              controller: _nameCtrl,
              prefix: const Icon(Icons.person_outline_rounded,
                  size: 18, color: kTextHint),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),

            // Business / Brand Name
            OnboardingField(
              label: 'Business / Brand Name',
              hint: 'Arjun Creative Studios',
              controller: _brandCtrl,
              prefix: const Icon(Icons.business_outlined,
                  size: 18, color: kTextHint),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),

            // Email
            OnboardingField(
              label: 'Email Address',
              hint: 'arjun@studio.co',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              prefix: const Icon(Icons.email_outlined,
                  size: 18, color: kTextHint),
              validator: (v) =>
                  v != null && v.contains('@') ? null : 'Enter valid email',
            ),
            const SizedBox(height: 16),

            // Phone with country code prefix
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Phone Number',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) =>
                      v != null && v.length >= 10 ? null : 'Enter valid phone',
                  style: const TextStyle(
                    fontSize: 14,
                    color: kTextPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter phone number',
                    hintStyle:
                        const TextStyle(color: kTextHint, fontSize: 14),
                    filled: true,
                    fillColor: kSurfaceColor,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    prefixIcon: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🇮🇳',
                              style: TextStyle(fontSize: 16)),
                          const SizedBox(width: 4),
                          const Text('+91',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: kTextPrimary)),
                          const SizedBox(width: 4),
                          Icon(Icons.keyboard_arrow_down_rounded,
                              size: 16, color: kTextSecondary),
                          const SizedBox(width: 8),
                          Container(
                              width: 1,
                              height: 20,
                              color: kBorderColor),
                        ],
                      ),
                    ),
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
            const SizedBox(height: 16),

            // Short Bio
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Short Bio',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: kTextSecondary,
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _bioCtrl,
                      builder: (_, v, __) => Text(
                        '${v.text.length}/200',
                        style: const TextStyle(
                            fontSize: 11, color: kTextHint),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _bioCtrl,
                  maxLines: 3,
                  maxLength: 200,
                  buildCounter: (_, {required currentLength,
                    required isFocused,
                    required maxLength}) => const SizedBox.shrink(),
                  style: const TextStyle(
                      fontSize: 14, color: kTextPrimary),
                  decoration: InputDecoration(
                    hintText:
                        'Tell clients about your work, your studio, and what makes you unique.',
                    hintStyle:
                        const TextStyle(color: kTextHint, fontSize: 13),
                    filled: true,
                    fillColor: kSurfaceColor,
                    contentPadding: const EdgeInsets.all(14),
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
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomButton: OnboardingButton(
        label: widget.isEditing ? 'Save & Return' : 'Continue',
        onPressed: _handleContinue,
        isLoading: _isLoading,
      ),
    );
  }
}
