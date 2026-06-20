import 'package:flutter/material.dart';
import '../../core/constants.dart';

import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/vendor_service.dart';
import '../../core/upload_service.dart';

/// Verification & Documents Screen.
/// Shows verification progress and document upload status.
class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool _isLoading = true;
  bool _isUploading = false;
  Map<String, dynamic>? _documents;
  Map<String, dynamic>? _bankDetails;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final vendor = await VendorService().getCurrentVendor();
      if (mounted) {
        setState(() {
          _documents = vendor['documents'] as Map<String, dynamic>? ?? {};
          _bankDetails = vendor['bankDetails'] as Map<String, dynamic>? ?? {};
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadDocument(String dbField, bool isBank) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _isUploading = true);
      try {
        final fileObj = result.files.single;
        final fileData = {
          'name': fileObj.name,
          'path': kIsWeb ? null : fileObj.path,
          'bytes': fileObj.bytes,
        };

        String url;
        if (fileData['bytes'] != null) {
          url = await UploadService().uploadFileData(fileData, 'file');
        } else if (fileData['path'] != null) {
          final xfile = XFile(fileData['path'] as String);
          final bytes = await xfile.readAsBytes();
          url = await UploadService().uploadImageBytes(
              bytes, (fileData['name'] as String?) ?? 'upload.file');
        } else {
          throw Exception("Invalid file data");
        }

        if (isBank) {
          await VendorService().saveBankDetails({dbField: url});
        } else {
          await VendorService().saveDocuments({dbField: url});
        }
        await _fetchData(); // Refresh data

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Document uploaded successfully'),
            backgroundColor: kSuccessColor,
          ));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceAll('Exception:', '').trim()),
            backgroundColor: kWarningColor,
          ));
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  bool _isDocUploaded(String field) {
    if (_documents == null) return false;
    return _documents![field] != null &&
        _documents![field].toString().isNotEmpty;
  }

  bool _isBankUploaded() {
    if (_bankDetails == null) return false;
    return _bankDetails!['cheque_file'] != null &&
        _bankDetails!['cheque_file'].toString().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: kBgColor,
        body: Column(
          children: [
            _buildAppBar(context),
            const Expanded(
                child: Center(
                    child: CircularProgressIndicator(color: kPrimaryColor))),
          ],
        ),
      );
    }

    int uploadedCount = 0;
    if (_isDocUploaded('government_id')) uploadedCount++;
    if (_isDocUploaded('selfie')) uploadedCount++;
    if (_isDocUploaded('business_registration')) uploadedCount++;
    if (_isDocUploaded('address_proof')) uploadedCount++;
    if (_isBankUploaded()) uploadedCount++;

    double progress = uploadedCount / 5;

    return Scaffold(
      backgroundColor: kBgColor,
      body: Column(
        children: [
          _buildAppBar(context),
          if (_isUploading) const LinearProgressIndicator(color: kPrimaryColor),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                // Progress indicator
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Verification Progress',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('$uploadedCount of 5',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF34D399)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                          uploadedCount == 5
                              ? 'All documents uploaded successfully'
                              : 'Complete remaining documents to get verified',
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.7))),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text('DOCUMENTS',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: kTextSecondary,
                        letterSpacing: 1.0)),
                const SizedBox(height: 12),

                _DocTile(
                  icon: Icons.badge_outlined,
                  title: 'Government ID',
                  subtitle: 'Aadhaar or PAN card',
                  isUploaded: _isDocUploaded('government_id'),
                  onTap: () => _uploadDocument('government_id', false),
                ),
                _DocTile(
                  icon: Icons.camera_front_outlined,
                  title: 'Selfie Verification',
                  subtitle: 'Photo matching your ID',
                  isUploaded: _isDocUploaded('selfie'),
                  onTap: () => _uploadDocument('selfie', false),
                ),
                _DocTile(
                  icon: Icons.business_outlined,
                  title: 'Business Registration',
                  subtitle: 'GST certificate or license',
                  isUploaded: _isDocUploaded('business_registration'),
                  onTap: () => _uploadDocument('business_registration', false),
                ),
                _DocTile(
                  icon: Icons.location_on_outlined,
                  title: 'Address Proof',
                  subtitle: 'Utility bill or rental agreement',
                  isUploaded: _isDocUploaded('address_proof'),
                  onTap: () => _uploadDocument('address_proof', false),
                ),
                _DocTile(
                  icon: Icons.account_balance_outlined,
                  title: 'Bank Verification',
                  subtitle: 'Bank statement or cheque',
                  isUploaded: _isBankUploaded(),
                  onTap: () => _uploadDocument('cheque_file', true),
                ),

                const SizedBox(height: 24),

                if (uploadedCount < 5)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Tap on any missing document above to upload it.'),
                          backgroundColor: kPrimaryColor,
                        ));
                      },
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Upload Missing Documents',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),

                const SizedBox(height: 32),
              ],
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
              onTap: () => Navigator.pop(context),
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
            const Text('Verification & Documents',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: kTextPrimary)),
          ],
        ),
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isUploaded;
  final VoidCallback onTap;

  const _DocTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isUploaded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = isUploaded ? 'Uploaded' : 'Not Uploaded';
    final statusColor = isUploaded ? kSuccessColor : kTextHint;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: isUploaded ? kSuccessLight : kPrimaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: isUploaded ? kSuccessColor : kPrimaryColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: kTextPrimary)),
                  const SizedBox(height: 1),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: kTextSecondary)),
                ],
              ),
            ),
            if (!isUploaded)
              const Icon(Icons.upload_rounded, size: 16, color: kPrimaryColor),
            const SizedBox(width: 6),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(status,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: statusColor)),
            ),
          ],
        ),
      ),
    );
  }
}
