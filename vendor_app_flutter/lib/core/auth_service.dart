import 'dart:convert' show jsonDecode, jsonEncode;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'api_client.dart';

/// Mirrors authService.js — handles login, register, logout, token storage.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final _storage = const FlutterSecureStorage();
  final _dio = ApiClient().dio;

  bool _googleSignInInitialized = false;

  Future<void> _initGoogleSignIn() async {
    if (!_googleSignInInitialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId: '900673747557-ato1lrqoib1mn8l2sf3cj1tbqus7s4vk.apps.googleusercontent.com',
      );
      _googleSignInInitialized = true;
    }
  }

  // ── Google Sign In ──
  Future<Map<String, dynamic>> signInWithGoogle({bool isLogin = false}) async {
    try {
      await _initGoogleSignIn();
      GoogleSignInAccount? googleUser;
      try {
        googleUser = await GoogleSignIn.instance.authenticate();
      } catch (e) {
        // User canceled or other error during sign in
        return {};
      }
      
      if (googleUser == null) return {};

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) throw Exception('Google Auth failed to provide an ID token');

      final response = await _dio.post('/auth/google', data: {
        'idToken': idToken,
        'user_type': 'vendor',
        'mode': isLogin ? 'login' : 'signup',
      });
      final data = response.data as Map<String, dynamic>;
      await _persistSession(data);
      return data;
    } catch (e) {
      rethrow;
    }
  }

  // ── Register ─────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> register(
    String email,
    String password,
    Map<String, dynamic> metadata,
  ) async {
    final response = await _dio.post('/auth/register', data: {
      'email': email,
      'password': password,
      'user_type': 'vendor',
      'metadata': metadata,
    });
    final data = response.data as Map<String, dynamic>;
    await _persistSession(data);
    return data;
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
      'required_role': 'vendor',
    });
    final data = response.data as Map<String, dynamic>;
    await _persistSession(data);
    return data;
  }

  // ── Send OTP ─────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> sendOtp(String phone, {String? mode}) async {
    final response = await _dio.post('/auth/send-otp', data: {
      'phone': phone,
      if (mode != null) 'mode': mode,
    });
    return response.data as Map<String, dynamic>;
  }

  // ── Verify OTP ───────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> verifyOtp(
    String phone, 
    String code, 
    {String mode = 'login', String? name, String? email}
  ) async {
    final response = await _dio.post('/auth/verify-otp', data: {
      'phone': phone,
      'code': code,
      'mode': mode,
      if (name != null) 'name': name,
      if (email != null) 'email': email,
    });
    final data = response.data as Map<String, dynamic>;
    // Persist session if token is provided (login or signup)
    if (data['token'] != null) {
      await _persistSession(data);
    }
    return data;
  }

  // ── Verify New Phone (Google sign-up flow) ───────────────────────────────
  Future<Map<String, dynamic>> verifyNewPhone(String phone, String code) async {
    final response = await _dio.post('/auth/verify-new-phone', data: {
      'phone': phone,
      'otp': code,
    });
    return response.data as Map<String, dynamic>;
  }

  // Removed old registerWithPhone since it's now handled via sendOtp + verifyOtp

  // ── Logout ─────────────────────────────────────────────────────────────
  Future<void> logout() async {
    await _storage.delete(key: 'jwt_token');
    await _storage.delete(key: 'user_data');
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {} // Ignore if not signed in with google
    OneSignal.logout();
    await _storage.deleteAll();
  }

  // ── Current User ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> getCurrentUser() async {
    final raw = await _storage.read(key: 'user');
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<String?> getToken() => _storage.read(key: 'auth_token');

  Future<bool> isAuthenticated() async {
    final token = await _storage.read(key: 'auth_token');
    return token != null && token.isNotEmpty;
  }

  Future<void> updateUser(Map<String, dynamic> updates) async {
    final current = await getCurrentUser();
    if (current != null) {
      current.addAll(updates);
      await _storage.write(key: 'user', value: jsonEncode(current));
    }
  }

  // ── Internal helpers ──────────────────────────────────────────────────────
  Future<void> _persistSession(Map<String, dynamic> data) async {
    if (data['token'] != null) {
      await _storage.write(key: 'auth_token', value: data['token'] as String);
    }
    if (data['vendorId'] != null) {
      await _storage.write(
          key: 'vendor_id', value: data['vendorId'].toString());
      OneSignal.login("vendor_${data['vendorId']}");
    }
    final user = {
      ...(data['user'] as Map<String, dynamic>? ?? {}),
      'vendorId': data['vendorId'],
      'onboardingStatus': data['onboardingStatus'],
      'currentStep': data['currentStep'],
      'verificationStatus': data['verificationStatus'],
    };
    await _storage.write(key: 'user', value: jsonEncode(user));
  }
}
