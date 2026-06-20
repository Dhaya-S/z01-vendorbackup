import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../widgets/onboarding_container.dart';
import '../../widgets/step_progress_bar.dart';
import '../../widgets/upload_card.dart';
import '../../services/vendor_service.dart';
import 'step3_bank_details.dart';

class Step2KycUpload extends StatefulWidget {
  const Step2KycUpload({super.key});

  @override
  State<Step2KycUpload> createState() => _Step2KycUploadState();
}

class _Step2KycUploadState extends State<Step2KycUpload> {
  final Map<String, PlatformFile?> _uploadedFiles = {
    'Registration Certificate': null,
    'PAN Card': null,
    'GST Certificate': null,
    'Owner ID Proof': null,
    'Proof of Address': null,
  };

  bool _isLoading = false;

  final Map<String, String> _dbMapping = {
    'Registration Certificate': 'company_registration',
    'PAN Card': 'pan_card',
    'GST Certificate': 'gst_certificate',
    'Owner ID Proof': 'owner_id',
    'Proof of Address': 'address_proof',
  };

  void _handleUpload(String key, PlatformFile? file) {
    setState(() {
      _uploadedFiles[key] = file;
    });
  }

  Future<void> _continue() async {
    // Basic check: first 2 are mandatory
    if (_uploadedFiles['Registration Certificate'] == null || 
        _uploadedFiles['PAN Card'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please upload at least Registration and PAN card")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final vendor = await VendorService.getCurrentVendor();
      if (vendor == null) throw Exception("Vendor profile not found. Please go back.");

      final vendorId = vendor['id'];

      // Upload files that aren't null
      for (var entry in _uploadedFiles.entries) {
        if (entry.value != null) {
          final dbColumn = _dbMapping[entry.key]!;
          await VendorService.uploadDocument(vendorId, dbColumn, entry.value!);
        }
      }

      if (!mounted) return;
      
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const Step3BankDetails()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Upload Error: ${e.toString()}")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingContainer(
      title: "KYC Document Upload",
      subtitle: "Upload clear scans of your business and identity documents for verification.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StepProgressBar(currentStep: 2, totalSteps: 6),
          
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.8,
            children: _uploadedFiles.keys.map((key) {
              return UploadCard(
                title: key,
                fileName: _uploadedFiles[key]?.name,
                isUploaded: _uploadedFiles[key] != null,
                onUpload: (file) => _handleUpload(key, file),
              );
            }).toList(),
          ),
          
          const SizedBox(height: 48),
          
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text("Back"),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: ElevatedButton(
                  onPressed: _continue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF673AB7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading 
                      ? const Center(child: CircularProgressIndicator(color: Colors.white))
                      : const Text("Continue", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
