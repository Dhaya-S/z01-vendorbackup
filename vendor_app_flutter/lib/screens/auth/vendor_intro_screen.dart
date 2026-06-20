import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class VendorIntroScreen extends StatelessWidget {
  const VendorIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const kDarkPurple = Color(0xFF6B21A8);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    // Logo Header
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: kDarkPurple,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.star_rounded, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'CreatorSpace',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: kDarkPurple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    
                    // Hero UI Card
                    const _HeroCard(),
                    
                    const SizedBox(height: 32),
                    
                    const Text(
                      'Manage your creative\nbusiness effortlessly',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E1B4B),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'List studios, rent equipment, and manage\nbookings — all in one place.',
                      style: TextStyle(
                        fontSize: 15,
                        color: Color(0xFF6B7280),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
            
            // Fixed Bottom Actions
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: const BoxDecoration(
                color: Color(0xFFF9FAFB),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kDarkPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => context.go('/'),
                      child: const Text('Login to Account', 
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: kDarkPurple, width: 1.5),
                        foregroundColor: kDarkPurple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => context.go('/register'),
                      child: const Text('Create Provider Account', 
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                      children: [
                        TextSpan(text: 'By continuing, you agree to our '),
                        TextSpan(text: 'Terms', style: TextStyle(color: kDarkPurple, fontWeight: FontWeight.bold)),
                        TextSpan(text: ' & '),
                        TextSpan(text: 'Privacy Policy', style: TextStyle(color: kDarkPurple, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    const kDarkPurple = Color(0xFF6B21A8);
    const kLightPurple = Color(0xFFF3E8FF);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kLightPurple,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          // Studio Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: kDarkPurple.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.videocam_outlined, color: kDarkPurple, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Studio A — Bandra\nWest', 
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.2, color: Color(0xFF1E1B4B))),
                      const SizedBox(height: 4),
                      Text('Photography Studio • 3\nbookings today', 
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade500, height: 1.2)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: kDarkPurple,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('₹2,500/hr', 
                    style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          
          // Two Cards Row
          Row(
            children: [
              // Equipment Card
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: kDarkPurple.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFAF5FF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.mic_none_rounded, color: kDarkPurple, size: 16),
                      ),
                      const SizedBox(height: 16),
                      const Text('Equipment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E1B4B))),
                      const SizedBox(height: 2),
                      Text('14 items listed', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Revenue Card
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kDarkPurple,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: kDarkPurple.withValues(alpha: 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('This Month', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                      const SizedBox(height: 8),
                      const Text('₹1.2L', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white, size: 14),
                          const SizedBox(width: 2),
                          Text('+23% vs last', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Bookings Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                // Avatars Stack
                const SizedBox(
                  width: 70,
                  height: 28,
                  child: Stack(
                    children: [
                      Positioned(left: 0, child: _Avatar(color: Color(0xFF4C1D95), text: 'R')),
                      Positioned(left: 20, child: _Avatar(color: Color(0xFF6D28D9), text: 'A')),
                      Positioned(left: 40, child: _Avatar(color: Color(0xFF8B5CF6), text: 'SM')),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Text('+8 more', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5), // Light green
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text('11 Active Bookings', 
                    style: TextStyle(color: Color(0xFF059669), fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final Color color;
  final String text;
  const _Avatar({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Center(
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
