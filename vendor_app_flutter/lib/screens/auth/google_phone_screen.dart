import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../core/auth_service.dart';

/// Shown after Google sign-up to collect & verify phone number via OTP.
class GooglePhoneScreen extends StatefulWidget {
  const GooglePhoneScreen({super.key});

  @override
  State<GooglePhoneScreen> createState() => _GooglePhoneScreenState();
}

class _GooglePhoneScreenState extends State<GooglePhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  bool _isLoading = false;

  final List<Map<String, String>> _countries = [
    {'code': '+91', 'flag': '🇮🇳', 'name': 'India'},
    {'code': '+1', 'flag': '🇺🇸', 'name': 'United States'},
    {'code': '+44', 'flag': '🇬🇧', 'name': 'United Kingdom'},
    {'code': '+61', 'flag': '🇦🇺', 'name': 'Australia'},
    {'code': '+971', 'flag': '🇦🇪', 'name': 'UAE'},
  ];
  late String _selectedCountryCode;

  @override
  void initState() {
    super.initState();
    _selectedCountryCode = _countries[0]['code']!;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final phone = _phoneCtrl.text.trim();
      final normalizedPhone = phone.startsWith('+') ? phone : '$_selectedCountryCode$phone';

      await AuthService().sendOtp(normalizedPhone);

      if (!mounted) return;
      // Navigate to OTP screen with mode 'update-phone'
      context.push('/verify-otp', extra: {
        'phone': normalizedPhone,
        'mode': 'update-phone',
      });
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = e.response?.data?['message'] ?? e.message ?? 'Network error';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg.toString()),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceAll('Exception:', '').trim()),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const kDarkPurple = Color(0xFF6B21A8);
    const kTextDark = Color(0xFF1E1B4B);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleSendOtp,
              style: ElevatedButton.styleFrom(
                backgroundColor: kDarkPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : const Text('Send OTP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button
              GestureDetector(
                onTap: () => context.go('/register'),
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8)],
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: kTextDark),
                ),
              ),
              const SizedBox(height: 32),

              // Phone icon
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF6B21A8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.phone_android_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 24),

              const Text(
                'Verify Your Number',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kTextDark, height: 1.2),
              ),
              const SizedBox(height: 10),
              const Text(
                'We\'ll send a 6-digit code to your mobile number to verify your account.',
                style: TextStyle(fontSize: 15, color: Color(0xFF6B7280), height: 1.5),
              ),
              const SizedBox(height: 36),

              // Phone input
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Phone Number',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kTextDark),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
                      ),
                      child: Row(
                        children: [
                          // Country code picker
                          GestureDetector(
                            onTap: () async {
                              final selected = await showModalBottomSheet<Map<String, String>>(
                                context: context,
                                builder: (_) => ListView(
                                  children: _countries.map((c) => ListTile(
                                    leading: Text(c['flag']!, style: const TextStyle(fontSize: 22)),
                                    title: Text('${c['name']} (${c['code']})'),
                                    onTap: () => Navigator.pop(context, c),
                                  )).toList(),
                                ),
                              );
                              if (selected != null) {
                                setState(() => _selectedCountryCode = selected['code']!);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                              decoration: BoxDecoration(
                                border: Border(right: BorderSide(color: Colors.grey.shade200)),
                              ),
                              child: Text(
                                '${_countries.firstWhere((c) => c['code'] == _selectedCountryCode)['flag']} $_selectedCountryCode',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kTextDark),
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextFormField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              decoration: const InputDecoration(
                                hintText: 'Enter phone number',
                                hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return 'Phone number is required';
                                if (val.trim().length < 10) return 'Enter a valid phone number';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
