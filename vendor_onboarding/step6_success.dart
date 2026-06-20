import 'package:flutter/material.dart';
import '../../widgets/onboarding_container.dart';
import '../../widgets/step_progress_bar.dart';

class Step6Success extends StatelessWidget {
  const Step6Success({super.key});

  @override
  Widget build(BuildContext context) {
    return OnboardingContainer(
      title: "Success!",
      child: Column(
        children: [
          const StepProgressBar(currentStep: 6, totalSteps: 6),
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.all(40),
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5E9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 80,
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            "Application Submitted!",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            "Your vendor account is under verification. Our team will review your documents and bank details. You will receive an email once your account is approved.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600], fontSize: 16, height: 1.5),
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                // In a real app, go to Vendor Dashboard
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF673AB7),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                "Go to Dashboard",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(foregroundColor: Colors.grey[600]),
            child: const Text("Need help? Contact support"),
          ),
        ],
      ),
    );
  }
}
