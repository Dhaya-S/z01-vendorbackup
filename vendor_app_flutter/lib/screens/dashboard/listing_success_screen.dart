import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ListingSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> listingPayload;
  const ListingSuccessScreen({super.key, required this.listingPayload});

  @override
  Widget build(BuildContext context) {
    final title = listingPayload['listing_title'] ?? 'Studio Listing';
    final subCategory = listingPayload['sub_category'] ?? 'Photography';
    final price = listingPayload['price_per_hour']?.toString() ?? '0';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              
              // Success Icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Center(
                  child: Icon(Icons.check_circle_outline_rounded, 
                    color: Color(0xFF16A34A), size: 40),
                ),
              ),
              const SizedBox(height: 32),
              
              const Text(
                'Studio Listing Published',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E1B4B),
                ),
              ),
              const SizedBox(height: 16),
              
              const Text(
                'Your listing is now live and visible to customers on the marketplace.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6B7280),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),
              
              // Mini Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF5FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Listing', style: TextStyle(fontSize: 10, color: Color(0xFF6B7280))),
                    const SizedBox(height: 4),
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF6B21A8))),
                    const SizedBox(height: 4),
                    Text('$subCategory · ₹$price per hour', style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
                  ],
                ),
              ),
              
              const Spacer(),
              
              ElevatedButton(
                onPressed: () => context.go('/dashboard'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6B21A8),
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Back to Listings', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
