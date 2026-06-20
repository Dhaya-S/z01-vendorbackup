import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import '../../core/constants.dart';
import '../../core/upload_service.dart';
import '../../core/vendor_service.dart';
import 'report_delivery_issue_screen.dart';

class ConfirmDeliveryScreen extends StatefulWidget {
  final Map<String, dynamic> booking;

  const ConfirmDeliveryScreen({super.key, required this.booking});

  @override
  State<ConfirmDeliveryScreen> createState() => _ConfirmDeliveryScreenState();
}

class _ConfirmDeliveryScreenState extends State<ConfirmDeliveryScreen> {
  final List<XFile> _pickedImages = [];
  bool _isUploading = false;

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _pickedImages.addAll(images);
      });
    }
  }

  Future<void> _takePhoto() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      setState(() {
        _pickedImages.add(image);
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _pickedImages.removeAt(index);
    });
  }

  Future<void> _submitDelivery() async {
    if (_pickedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload at least one image as proof of delivery.')),
      );
      return;
    }

    setState(() => _isUploading = true);
    try {
      final paths = _pickedImages.map((f) => f.path).toList();
      final urls = await UploadService().uploadFiles(paths);

      await VendorService().markAsDelivered(widget.booking['id'].toString(), urls);

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to submit delivery proof. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.booking['item_name'] ?? widget.booking['listing_title'] ?? 'Listing';
    
    final String dateStr = widget.booking['date'] ??
        (widget.booking['start_date'] != null
            ? widget.booking['start_date'].toString().split('T')[0]
            : 'Today');
            
    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      formattedDate = '${months[d.month - 1]} ${d.day}, ${d.year}';
    } catch (_) {}

    final String timeStr = widget.booking['start_time'] ?? '00:00';
    final String duration = widget.booking['duration'] != null ? '${widget.booking['duration']} hrs' : '—';
    final double amountVal = double.tryParse((widget.booking['total_price'] ?? widget.booking['total_amount'])?.toString() ?? '0') ?? 0;
    final String amount = amountVal > 0 ? '₹${amountVal.toStringAsFixed(0)}' : '—';
    final String? imageUrl = widget.booking['image_1']?.toString();
    final bool hasImage = imageUrl != null && imageUrl.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Confirm Delivery', style: TextStyle(color: kTextPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Please verify the handover before notifying the customer.', style: TextStyle(color: kTextSecondary, fontSize: 14)),
            const SizedBox(height: 24),
            
            // Booking Details Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 100,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9D5FF),
                      borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                      image: hasImage ? DecorationImage(
                        image: NetworkImage(imageUrl),
                        fit: BoxFit.cover,
                      ) : null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kTextPrimary)),
                        const SizedBox(height: 20),
                        _buildDetailRow('Date', formattedDate),
                        const SizedBox(height: 12),
                        _buildDetailRow('Time', timeStr),
                        const SizedBox(height: 12),
                        _buildDetailRow('Duration', duration),
                        const SizedBox(height: 12),
                        _buildDetailRow('Amount', amount, isBold: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            const Text('Delivery Proof', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kTextPrimary)),
            const SizedBox(height: 6),
            const Text('Upload images or screenshots of hand-off.', style: TextStyle(fontSize: 12, color: kTextSecondary)),
            const SizedBox(height: 16),
            
            // Buttons Row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _takePhoto,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        border: Border.all(color: const Color(0xFFE9D5FF), width: 1.5, style: BorderStyle.solid),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.camera_alt_outlined, color: Color(0xFF9333EA)),
                          SizedBox(width: 8),
                          Text('Take Photo', style: TextStyle(color: Color(0xFF9333EA), fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: _pickImages,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        border: Border.all(color: const Color(0xFFE9D5FF), width: 1.5, style: BorderStyle.solid),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.upload_file_outlined, color: Color(0xFF9333EA)),
                          SizedBox(width: 8),
                          Text('Upload Images', style: TextStyle(color: Color(0xFF9333EA), fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            if (_pickedImages.isNotEmpty) ...[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _pickedImages.asMap().entries.map((entry) {
                  return Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                          image: DecorationImage(
                            image: kIsWeb
                                ? NetworkImage(entry.value.path) as ImageProvider
                                : FileImage(File(entry.value.path)),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () => _removeImage(entry.key),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close, color: Colors.white, size: 14),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
            ],
            
            // Info banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E8FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, color: Color(0xFF7E22CE), size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Once submitted, the customer will receive a confirmation request on their app.',
                      style: TextStyle(color: Color(0xFF6B21A8), fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Submit Buttons
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isUploading ? null : _submitDelivery,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF7E22CE),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isUploading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Mark as Delivered', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ReportDeliveryIssueScreen(booking: widget.booking),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Report Delivery Issue', style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: kTextSecondary, fontSize: 13)),
        Text(value, style: TextStyle(color: kTextPrimary, fontSize: 13, fontWeight: isBold ? FontWeight.bold : FontWeight.w500)),
      ],
    );
  }
}
