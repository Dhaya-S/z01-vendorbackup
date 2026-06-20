import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'api_client.dart';

/// Handles multipart file uploads to the NestJS backend → Cloudflare R2.
/// Backend endpoints:
///   POST /upload/file   → private docs bucket (KYC, bank docs)
///   POST /upload/image  → public listings bucket (profile photo, listing images)
class UploadService {
  static final UploadService _instance = UploadService._internal();
  factory UploadService() => _instance;
  UploadService._internal();

  final _dio = ApiClient().dio;

  Future<MultipartFile> _createMultipartFile(String path) async {
    if (kIsWeb) {
      // On web, 'path' is a blob: URL. We must fetch its bytes.
      final response = await Dio().get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      final filename = path.split('/').last;
      return MultipartFile.fromBytes(
        response.data!,
        filename: filename.contains('.') ? filename : 'upload.jpg',
      );
    } else {
      return await MultipartFile.fromFile(path);
    }
  }

  /// Upload a private document (KYC, bank docs) → Cloudflare R2 private bucket.
  /// [fieldName] must be 'file' for the backend FileInterceptor to pick it up.
  Future<String> uploadFile(String filePath, String fieldName) async {
    final formData = FormData.fromMap({
      'file': await _createMultipartFile(filePath),
    });
    final response = await _dio.post(
      '/upload/file',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    final data = response.data as Map<String, dynamic>;
    return (data['url'] ?? data['fileUrl'] ?? '') as String;
  }

  /// Upload a file from raw data (useful for file_picker on Web which returns bytes)
  Future<String> uploadFileData(Map<String, dynamic> fileData, String fieldName) async {
    MultipartFile file;
    if (fileData['bytes'] != null) {
      final List<int> bytes = fileData['bytes'] as List<int>;
      final filename = fileData['name'] as String;
      file = MultipartFile.fromBytes(
        bytes,
        filename: filename.contains('.') ? filename : 'upload.jpg',
      );
    } else {
      file = await MultipartFile.fromFile(fileData['path'] as String);
    }

    final formData = FormData.fromMap({
      'file': file,
    });
    final response = await _dio.post(
      '/upload/file',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    final data = response.data as Map<String, dynamic>;
    return (data['url'] ?? data['fileUrl'] ?? '') as String;
  }

  /// Upload a public image (profile photo, listing image) → Cloudflare R2 public bucket.
  Future<String> uploadImage(String filePath) async {
    final formData = FormData.fromMap({
      'file': await _createMultipartFile(filePath),
    });
    final response = await _dio.post(
      '/upload/image',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    final data = response.data as Map<String, dynamic>;
    return (data['url'] ?? data['fileUrl'] ?? '') as String;
  }

  /// Upload a public image from raw bytes (cross-platform safe, avoids file path issues).
  Future<String> uploadImageBytes(List<int> bytes, String filename) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename.contains('.') ? filename : 'upload.jpg',
      ),
    });
    final response = await _dio.post(
      '/upload/image',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    final data = response.data as Map<String, dynamic>;
    return (data['url'] ?? data['fileUrl'] ?? '') as String;
  }

  /// Upload multiple files. Returns list of public URLs.
  Future<List<String>> uploadFiles(List<String> filePaths) async {
    final files = await Future.wait(
      filePaths.map((p) => _createMultipartFile(p)),
    );
    final formData = FormData.fromMap({'files': files});
    final response = await _dio.post(
      '/upload/multiple',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    final data = response.data;
    if (data is List) return data.map((e) => e.toString()).toList();
    if (data is Map && data['urls'] != null) {
      return (data['urls'] as List).map((e) => e.toString()).toList();
    }
    return [];
  }
}
