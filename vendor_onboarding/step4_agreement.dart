import 'package:flutter/material.dart';
import '../../widgets/onboarding_container.dart';
import '../../widgets/step_progress_bar.dart';
import 'step5_review.dart';

class Step4Agreement extends StatefulWidget {
  const Step4Agreement({super.key});

  @override
  State<Step4Agreement> createState() => _Step4AgreementState();
}

class _Step4AgreementState extends State<Step4Agreement> {
  bool _agreed = false;

  void _continue() {
    if (_agreed) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const Step5Review()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please agree to the Vendor Agreement to proceed")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingContainer(
      title: "Vendor Agreement",
      subtitle: "Please review our commission structure and policies for vendors.",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StepProgressBar(currentStep: 4, totalSteps: 6),
          
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7FA),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _AgreementSection(
                  title: "1. Commission Structure",
                  content: "Z01 Marketplace charges a platform fee of 15% on every successful booking. This includes payment processing fees and platform maintenance. Vendors receive 85% of the total booking value.",
                ),
                const SizedBox(height: 24),
                const _AgreementSection(
                  title: "2. Cancellation Policy",
                  content: "Cancellations by vendors within 48 hours of the booking will incur a 10% penalty. Customers are eligible for a full refund if the cancellation occurs more than 7 days before the event.",
                ),
                const SizedBox(height: 24),
                const _AgreementSection(
                  title: "3. Payout Cycle",
                  content: "Payouts are initiated exactly 48 hours after the successful completion of the service/event, provided there are no disputes raised by the client.",
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Checkbox(
                      value: _agreed,
                      onChanged: (val) => setState(() => _agreed = val!),
                      activeColor: const Color(0xFF673AB7),
                    ),
                    const Expanded(
                      child: Text(
                        "I have read and I agree to the Z01 Vendor Agreement and Service Policies.",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
                  child: const Text("Continue", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AgreementSection extends StatelessWidget {
  final String title;
  final String content;

  const _AgreementSection({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF673AB7)),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: TextStyle(color: Colors.grey[700], height: 1.5),
        ),
      ],
    );
  }
}
