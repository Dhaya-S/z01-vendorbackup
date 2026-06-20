import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../widgets/onboarding_container.dart';
import '../../widgets/step_progress_bar.dart';
import '../../services/vendor_service.dart';
import 'step4_agreement.dart';

class Step3BankDetails extends StatefulWidget {
  const Step3BankDetails({super.key});

  @override
  State<Step3BankDetails> createState() => _Step3BankDetailsState();
}

class _Step3BankDetailsState extends State<Step3BankDetails> {
  final _formKey = GlobalKey<FormState>();
  final _holderController = TextEditingController();
  final _bankController = TextEditingController();
  final _accountController = TextEditingController();
  final _ifscController = TextEditingController();
  
  PlatformFile? _chequeFile;
  bool _isLoading = false;
  String _verificationStatus = "For Verify"; // "For Verify" (Yellow), "Verified" (Green)

  Future<void> _pickCheque() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result != null) {
      setState(() => _chequeFile = result.files.first);
    }
  }

  Future<void> _continue() async {
    if (_formKey.currentState!.validate() && _chequeFile != null) {
      setState(() => _isLoading = true);
      
      try {
        final vendor = await VendorService.getCurrentVendor();
        if (vendor == null) throw Exception("Vendor profile not found.");

        await VendorService.saveBankDetails(
          vendorId: vendor['id'],
          holderName: _holderController.text.trim(),
          bankName: _bankController.text.trim(),
          accountNumber: _accountController.text.trim(),
          ifscCode: _ifscController.text.trim(),
          chequeFile: _chequeFile,
        );

        if (!mounted) return;
        
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const Step4Agreement()),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving bank details: ${e.toString()}")),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    } else if (_chequeFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please upload your cancelled cheque")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingContainer(
      title: "Bank Details & Payout Setup",
      subtitle: "Configure where you would like to receive your payments.",
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StepProgressBar(currentStep: 3, totalSteps: 6),
            
            _buildStatusCard(),
            const SizedBox(height: 32),
            
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    label: "Account Holder Name",
                    controller: _holderController,
                    hint: "As per bank record",
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _buildTextField(
                    label: "Bank Name",
                    controller: _bankController,
                    hint: "e.g. HDFC Bank",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    label: "Account Number",
                    controller: _accountController,
                    hint: "0000 0000 0000",
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: _buildTextField(
                    label: "IFSC Code",
                    controller: _ifscController,
                    hint: "HDFC0001234",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            
            const Text(
              "Upload Cancelled Cheque",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 12),
            _buildChequeUploadArea(),
            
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
      ),
    );
  }

  Widget _buildStatusCard() {
    bool isVerified = _verificationStatus == "Verified";
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isVerified ? const Color(0xFFE8F5E9) : const Color(0xFFFFFDE7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isVerified ? const Color(0xFF81C784) : const Color(0xFFFFF176),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isVerified ? Icons.verified : Icons.info_outline,
            color: isVerified ? Colors.green[700] : Colors.orange[700],
          ),
          const SizedBox(width: 12),
          Text(
            "Account Status: ",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isVerified ? Colors.green[900] : Colors.orange[900],
            ),
          ),
          Text(
            _verificationStatus,
            style: TextStyle(
              color: isVerified ? Colors.green[900] : Colors.orange[900],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChequeUploadArea() {
    return InkWell(
      onTap: _pickCheque,
      child: Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _chequeFile != null ? const Color(0xFF4CAF50) : Colors.grey[300]!,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _chequeFile != null ? Icons.task_alt : Icons.cloud_upload_outlined,
              size: 40,
              color: _chequeFile != null ? Colors.green : Colors.grey,
            ),
            const SizedBox(height: 8),
            Text(
              _chequeFile != null ? "${_chequeFile!.name} uploaded" : "Click to upload cancelled cheque",
              style: TextStyle(color: _chequeFile != null ? Colors.green : Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
          ),
          validator: (value) => (value == null || value.isEmpty) ? "Required" : null,
        ),
      ],
    );
  }
}
