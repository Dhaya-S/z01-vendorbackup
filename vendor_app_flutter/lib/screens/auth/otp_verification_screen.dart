import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../core/auth_service.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phone;
  final String mode; // 'login' or 'signup'
  final String? name;
  final String? email;

  const OtpVerificationScreen({
    super.key,
    required this.phone,
    required this.mode,
    this.name,
    this.email,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  
  bool _isLoading = false;
  int _countdown = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var c in _controllers) { c.dispose(); }
    for (var f in _focusNodes) { f.dispose(); }
    super.dispose();
  }

  void _startTimer() {
    setState(() => _countdown = 30);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() => _countdown--);
      } else {
        timer.cancel();
      }
    });
  }

  void _handleResend() async {
    if (_countdown > 0) return;
    
    setState(() => _isLoading = true);
    try {
      await AuthService().sendOtp(widget.phone);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP Resent!'), backgroundColor: Colors.green),
      );
      _startTimer();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = e.response?.data?['message'] ?? e.message ?? 'Network error';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg.toString()), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleVerify() async {
    if (_isLoading) return;
    final code = _controllers.map((c) => c.text).join();
    if (code.length < 6) return;

    setState(() => _isLoading = true);
    try {
      if (widget.mode == 'update-phone') {
        // Google sign-up: verify the newly entered phone number
        await AuthService().verifyNewPhone(widget.phone, code);
        if (!mounted) return;
        // Phone verified — proceed to onboarding
        context.go('/onboarding/step-1');
        return;
      }

      final response = await AuthService().verifyOtp(
        widget.phone,
        code,
        mode: widget.mode,
        name: widget.name,
        email: widget.email,
      );
      
      if (!mounted) return;

      if (widget.mode == 'login') {
        if (response['onboardingStatus'] == 'Completed') {
          context.go('/dashboard');
        } else {
          final step = response['currentStep'] ?? 1;
          context.go('/onboarding/step-$step');
        }
      } else {
        // Signup mode verified successfully, go to onboarding
        context.go('/onboarding/step-1');
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = e.response?.data?['message'] ?? e.message ?? 'Network error';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg.toString()), backgroundColor: Colors.red.shade600));
      // Clear fields on error
      for (var c in _controllers) { c.clear(); }
      _focusNodes[0].requestFocus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll('Exception:', '').trim()), backgroundColor: Colors.red.shade600));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onChanged(String value, int index) {
    if (value.length > 1) {
      // Handle paste or autofill
      final code = value.replaceAll(RegExp(r'[^0-9]'), '');
      for (int i = 0; i < code.length && i < 6; i++) {
        _controllers[i].text = code[i];
      }
      if (code.length < 6) {
        _focusNodes[code.length].requestFocus();
      } else {
        _focusNodes[5].unfocus();
        if (!_isLoading) _handleVerify();
      }
      setState(() {});
      return;
    }

    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    
    setState(() {}); // Update button state
    
    // Auto-verify if all fields are filled
    if (_controllers.every((c) => c.text.isNotEmpty)) {
      if (!_isLoading) _handleVerify();
    }
  }

  @override
  Widget build(BuildContext context) {
    const kDarkPurple = Color(0xFF6B21A8);
    const kTextDark = Color(0xFF1E1B4B);
    final isComplete = _controllers.every((c) => c.text.isNotEmpty);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kDarkPurple,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                disabledBackgroundColor: const Color(0xFFE9D5FF),
                disabledForegroundColor: const Color(0xFFA855F7),
              ),
              onPressed: (!isComplete || _isLoading) ? null : _handleVerify,
              child: _isLoading
                  ? const SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Verify Number', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              // Back Button
              GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextDark, size: 20),
                ),
              ),
              const SizedBox(height: 32),
              
              // Phone Icon
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(color: const Color(0xFFFAF5FF), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.phone_android_rounded, color: kDarkPurple, size: 24),
              ),
              const SizedBox(height: 24),
              
              // Title
              const Text('Verify Your Number', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kTextDark)),
              const SizedBox(height: 8),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 15, color: Color(0xFF6B7280)),
                  children: [
                    const TextSpan(text: 'Enter the 6-digit code sent to '),
                    TextSpan(text: widget.phone, style: const TextStyle(fontWeight: FontWeight.bold, color: kTextDark)),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // OTP Fields
              AutofillGroup(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (index) {
                    return SizedBox(
                      width: 48,
                      child: RawKeyboardListener(
                        focusNode: FocusNode(),
                        onKey: (event) {
                          if (event is RawKeyDownEvent && event.logicalKey == LogicalKeyboardKey.backspace) {
                            if (_controllers[index].text.isEmpty && index > 0) {
                              _focusNodes[index - 1].requestFocus();
                              _controllers[index - 1].clear();
                              setState(() {});
                            }
                          }
                        },
                        child: TextField(
                          controller: _controllers[index],
                          focusNode: _focusNodes[index],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          autofillHints: index == 0 ? const [AutofillHints.oneTimeCode] : null,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kDarkPurple),
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kDarkPurple, width: 2)),
                          ),
                          onChanged: (value) => _onChanged(value, index),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 32),

              // Resend Text
              Center(
                child: GestureDetector(
                  onTap: _handleResend,
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                      children: [
                        const TextSpan(text: 'Resend code in '),
                        TextSpan(
                          text: _countdown > 0 ? '00:${_countdown.toString().padLeft(2, '0')}' : 'Now',
                          style: TextStyle(fontWeight: FontWeight.bold, color: _countdown > 0 ? kTextDark : kDarkPurple),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
