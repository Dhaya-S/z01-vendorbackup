import 'package:flutter/material.dart';
import '../../widgets/onboarding_container.dart';
import 'step1_business_details.dart';

class VendorIntroPage extends StatelessWidget {
  const VendorIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return OnboardingContainer(
      title: "Become a Z01 Vendor",
      subtitle: "Join our marketplace and connect with thousands of creators\nlooking to rent studio spaces and media equipment.",
      child: Column(
        children: [
          Row(
            children: [
              _buildFeatureCard(
                icon: Icons.attach_money,
                title: "Earn More Revenue",
                desc: "Maximize your asset utilization with our growing customer base.",
              ),
              const SizedBox(width: 16),
              _buildFeatureCard(
                icon: Icons.security,
                title: "Secure Payments",
                desc: "Get advance payments with our trusted payment system.",
              ),
              const SizedBox(width: 16),
              _buildFeatureCard(
                icon: Icons.dashboard_customize,
                title: "Easy Management",
                desc: "Manage bookings, branches, and listings from one dashboard.",
              ),
            ],
          ),
          const SizedBox(height: 32),
          
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    "Registration Checklist",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                const Center(
                  child: Text(
                    "Here's what you'll need to complete your onboarding",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 24),
                _buildCheckItem("Business details and contact information"),
                _buildCheckItem("Valid email and phone number (OTP verification)"),
                _buildCheckItem("KYC documents (Company Registration, PAN, GST, ID Proof)"),
                _buildCheckItem("Bank account details for payouts"),
                _buildCheckItem("Review and accept vendor agreement"),
              ],
            ),
          ),
          
          const SizedBox(height: 48),
          Center(
            child: SizedBox(
              width: 300,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const Step1BusinessDetails()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF673AB7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Start Vendor Registration",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 18),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Already have an account? Login",
                style: TextStyle(color: Color(0xFF673AB7), fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({required IconData icon, required String title, required String desc}) {
    return Expanded(
      child: Container(
        height: 180,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[100]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E5F5),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF673AB7), size: 24),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              desc,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const Icon(Icons.check_box, color: Color(0xFF673AB7), size: 20),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
        ],
      ),
    );
  }
}
