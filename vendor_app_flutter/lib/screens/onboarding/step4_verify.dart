import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import '../../core/upload_service.dart';
import '../../widgets/onboarding_widgets.dart';

/// Step 4 of 7 — Verify Your Account
class Step4Screen extends StatefulWidget {
  final bool isEditing;
  const Step4Screen({super.key, this.isEditing = false});

  @override
  State<Step4Screen> createState() => _Step4ScreenState();
}

class _Step4ScreenState extends State<Step4Screen> {
  Map<String, dynamic>? _govIdFile;
  Map<String, dynamic>? _selfieFile;
  Map<String, dynamic>? _businessFile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    try {
      final vendor = await VendorService().getCurrentVendor();
      final docs = vendor['documents'] as Map<String, dynamic>?;
      if (docs != null && mounted) {
        setState(() {
          if (docs['government_id'] != null) {
            _govIdFile = {'name': 'Government_ID_Uploaded', 'path': null, 'bytes': null};
          }
          if (docs['selfie'] != null) {
            _selfieFile = {'name': 'Selfie_Uploaded', 'path': null, 'bytes': null};
          }
          if (docs['business_registration'] != null) {
            _businessFile = {'name': 'Business_Reg_Uploaded', 'path': null, 'bytes': null};
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _pickFile(String type) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true, // ALWAYS fetch bytes to avoid 'path not found' errors in Dio
    );
    if (result != null && result.files.isNotEmpty) {
      final fileObj = result.files.single;
      final file = {
        'name': fileObj.name,
        'path': kIsWeb ? null : fileObj.path,
        'bytes': fileObj.bytes,
      };
      setState(() {
        switch (type) {
          case 'govId':
            _govIdFile = file;
            break;
          case 'selfie':
            _selfieFile = file;
            break;
          case 'business':
            _businessFile = file;
            break;
        }
      });
    }
  }

  /// Returns true when the fileMap contains an actual newly-picked file
  /// (either bytes on web or a path on mobile). Prefill placeholders have both null.
  bool _isNewFile(Map<String, dynamic>? fileMap) {
    if (fileMap == null) return false;
    return fileMap['bytes'] != null || fileMap['path'] != null;
  }

  Future<void> _handleSubmit() async {
    if (_govIdFile == null || _selfieFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload Government ID and Selfie Verification'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Upload to Cloudflare R2 private docs bucket only if a NEW file was picked.
      // On mobile:  bytes == null but path != null  → uploadFileData handles fromFile().
      // On web:     bytes != null but path == null  → uploadFileData handles fromBytes().
      // Prefill placeholders: both null → skip upload (keep existing URL in DB).
      // On mobile: read path via XFile to avoid 'cannot retrieve length of file' path issues
      Future<String> uploadSafe(Map<String, dynamic> fileData) async {
        if (fileData['bytes'] != null) {
          return await UploadService().uploadFileData(fileData, 'file');
        } else if (fileData['path'] != null) {
          final xfile = XFile(fileData['path'] as String);
          final bytes = await xfile.readAsBytes();
          return await UploadService().uploadImageBytes(bytes, fileData['name'] ?? 'upload.file');
        }
        throw Exception("Invalid file data");
      }

      String? govIdUrl;
      if (_isNewFile(_govIdFile)) {
        govIdUrl = await uploadSafe(_govIdFile!);
      }
      String? selfieUrl;
      if (_isNewFile(_selfieFile)) {
        selfieUrl = await uploadSafe(_selfieFile!);
      }
      String? bizUrl;
      if (_isNewFile(_businessFile)) {
        bizUrl = await uploadSafe(_businessFile!);
      }

      // Only proceed if at least one URL was produced (new upload) OR existing
      // placeholders exist (meaning docs are already saved — just advance step).
      final Map<String, dynamic> docsPayload = {
        if (govIdUrl != null) 'government_id': govIdUrl,
        if (selfieUrl != null) 'selfie': selfieUrl,
        if (bizUrl != null) 'business_registration': bizUrl,
      };

      // Save document URLs to Neon DB via backend (only when there is new data)
      if (docsPayload.isNotEmpty) {
        await VendorService().saveDocuments(docsPayload);
      }
      await VendorService().updateOnboardingStatus(5);

      if (!mounted) return;
      if (widget.isEditing) {
        context.go('/onboarding/step-7');
      } else {
        context.go('/onboarding/step-5');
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
    // We do NOT silent auto-save documents on back because file uploads take a long time
    // and would freeze the UI without a loading spinner. The user must click 'Submit Verification'
    // to save newly picked documents.
    if (mounted) context.go('/onboarding/step-3');
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      currentStep: 4,
      totalSteps: 7,
      stepLabel: 'VERIFY',
      title: 'Verify Your Account',
      subtitle:
          'Verification helps build trust with customers and unlocks all platform features.',
      onBack: _handleBack,
      body: Column(
        children: [
          _VerifyCard(
            icon: Icons.badge_outlined,
            title: 'Government ID',
            description:
                'Upload your Aadhaar, PAN or Passport. We\'ll verify your identity securely.',
            uploadedFile: _govIdFile,
            onUpload: () => _pickFile('govId'),
            isRequired: true,
          ),
          const SizedBox(height: 16),

          _VerifyCard(
            icon: Icons.face_outlined,
            title: 'Selfie Verification',
            description:
                'Take a clear selfie holding your government ID to confirm your identity.',
            uploadedFile: _selfieFile,
            onUpload: () => _pickFile('selfie'),
            isRequired: true,
          ),
          const SizedBox(height: 16),

          _VerifyCard(
            icon: Icons.store_outlined,
            title: 'Business Verification',
            description:
                'Upload your GSTIN, trade license, or business registration certificate.',
            uploadedFile: _businessFile,
            onUpload: () => _pickFile('business'),
            isRequired: false,
            isOptional: true,
          ),
          const SizedBox(height: 20),

          // Info note
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kPrimaryLight,
              borderRadius: BorderRadius.circular(kRadiusSm),
              border: Border.all(color: kPrimaryBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 16, color: kPrimaryColor),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Verification Review\nOur team reviews submitted documents within 24-48 hours. All data is encrypted and handled per our Privacy Policy.',
                    style: TextStyle(
                      fontSize: 12,
                      color: kPrimaryColor,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
      bottomButton: OnboardingButton(
        label: widget.isEditing ? 'Save & Return' : 'Submit Verification',
        onPressed: _handleSubmit,
        isLoading: _isLoading,
        enabled: _govIdFile != null && _selfieFile != null,
      ),
    );
  }
}

class _VerifyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Map<String, dynamic>? uploadedFile;
  final VoidCallback onUpload;
  final bool isRequired;
  final bool isOptional;

  const _VerifyCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.uploadedFile,
    required this.onUpload,
    required this.isRequired,
    this.isOptional = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUploaded = uploadedFile != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUploaded ? kSuccessLight : kSurfaceColor,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(
          color: isUploaded ? kSuccessColor : kBorderColor,
          width: isUploaded ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isUploaded ? kSuccessLight : kPrimaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isUploaded ? Icons.check_circle_rounded : icon,
                  size: 22,
                  color: isUploaded ? kSuccessColor : kPrimaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color:
                                isUploaded ? kSuccessColor : kTextPrimary,
                          ),
                        ),
                        if (isOptional) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: kBorderColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Optional',
                              style: TextStyle(
                                  fontSize: 9,
                                  color: kTextSecondary,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: const TextStyle(
                          fontSize: 12, color: kTextSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isUploaded)
            Row(
              children: [
                Icon(Icons.attach_file_rounded,
                    size: 14, color: kSuccessColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    uploadedFile!['name'] ?? 'Uploaded',
                    style: const TextStyle(
                      fontSize: 12,
                      color: kSuccessColor,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: onUpload,
                  child: const Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 12,
                      color: kPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onUpload,
                icon: const Icon(Icons.upload_rounded,
                    size: 16, color: kPrimaryColor),
                label: const Text(
                  'Upload Document',
                  style: TextStyle(
                    color: kPrimaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: kPrimaryBorder, width: 1.5),
                  backgroundColor: kBgColor,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kRadiusSm),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
