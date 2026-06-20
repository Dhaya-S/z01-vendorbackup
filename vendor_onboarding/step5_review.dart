import 'package:flutter/material.dart';
import '../../widgets/onboarding_container.dart';
import '../../widgets/step_progress_bar.dart';
import 'step6_success.dart';

class Step5Review extends StatelessWidget {
  const Step5Review({super.key});

  @override
  Widget build(BuildContext context) {
    return OnboardingContainer(
      title: "Review & Submit",
      subtitle: "Please verify all your details before final submission.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StepProgressBar(currentStep: 5, totalSteps: 6),
          
          _buildReviewSection(
            context,
            title: "Business Details",
            content: {
              "Brand Name": "Creative Studios Pvt Ltd",
              "Contact": "John Doe",
              "Phone": "+91 9876543210",
              "Business": "Private Limited",
            },
            stepIndex: 1,
          ),
          const SizedBox(height: 24),
          
          _buildReviewSection(
            context,
            title: "Documents",
            isStatus: true,
            statusLabel: "5 Documents Uploaded",
            statusIcon: Icons.check_circle,
            statusColor: Colors.green,
            stepIndex: 2,
          ),
          const SizedBox(height: 24),
          
          _buildReviewSection(
            context,
            title: "Bank Status",
            isStatus: true,
            statusLabel: "Bank Details Entered",
            statusIcon: Icons.account_balance,
            statusColor: const Color(0xFF673AB7),
            stepIndex: 3,
          ),
          const SizedBox(height: 24),
          
          _buildReviewSection(
            context,
            title: "Agreement Status",
            isStatus: true,
            statusLabel: "Signed and Agreed",
            statusIcon: Icons.assignment_turned_in,
            statusColor: Colors.green,
            stepIndex: 4,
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
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const Step6Success()),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF673AB7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text("Submit for Verification", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewSection(
    BuildContext context, {
    required String title,
    Map<String, String>? content,
    bool isStatus = false,
    String? statusLabel,
    IconData? statusIcon,
    Color? statusColor,
    required int stepIndex,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              TextButton.icon(
                onPressed: () {
                  // In a real app we'd navigate back to specific step
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.edit, size: 14),
                label: const Text("Edit"),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF673AB7)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isStatus)
            Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 20),
                const SizedBox(width: 12),
                Text(
                  statusLabel!,
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
                ),
              ],
            )
          else
            Wrap(
              spacing: 40,
              runSpacing: 16,
              children: content!.entries.map((e) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.key,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      e.value,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ],
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
