import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Backend URL strategy:
/// - Android physical device → http://127.0.0.1:3000
///     Uses `adb reverse tcp:3000 tcp:3000` (USB tunnel to PC — no WiFi/firewall needed)
///     Run once: adb reverse tcp:3000 tcp:3000
/// - Android emulator       → http://10.0.2.2:3000  (emulator loopback to PC)
/// - Windows/Web            → http://localhost:3000
// Set to true to use the hosted Render backend, or false for local development
const bool kUseProduction = true;

String _getBackendUrl() {
  if (kUseProduction) {
    return 'https://z01-backend-1.onrender.com';
  }
  if (kIsWeb) return 'http://localhost:3000';
  if (defaultTargetPlatform == TargetPlatform.android) {
    // - Android emulator   → http://10.0.2.2:3000
    // - Physical device via USB → Use adb reverse tcp:3000 tcp:3000 and return http://127.0.0.1:3000
    // If you are using an emulator, 10.0.2.2 is correct. If physical device, use 127.0.0.1 and run adb reverse.
    return 'http://10.0.2.2:3000'; // Defaulting to emulator
  }
  return 'http://localhost:3000';
}
final String kBackendBaseUrl = _getBackendUrl();

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;
  final _storage = const FlutterSecureStorage();

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: kBackendBaseUrl,
        connectTimeout: const Duration(seconds: 60), // Increased to 60s for Render free-tier cold starts
        receiveTimeout: const Duration(seconds: 60),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // --- Request interceptor: attach JWT token (mirrors apiService.js) ---
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: 'auth_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          // 401 → clear token and navigate to login (handled by caller)
          if (error.response?.statusCode == 401) {
            await _storage.deleteAll();
          }
          handler.next(error);
        },
      ),
    );

    if (kDebugMode) {
      dio.interceptors.add(LogInterceptor(
        requestHeader: true,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
        logPrint: (obj) => debugPrint('[API] ${obj.toString()}'),
      ));
    }
  }
}
