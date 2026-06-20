import 'api_client.dart';

class AvailabilityService {
  static final AvailabilityService _instance = AvailabilityService._internal();
  factory AvailabilityService() => _instance;
  AvailabilityService._internal();

  final _dio = ApiClient().dio;

  Future<Map<String, dynamic>> getDashboardStats() async {
    final r = await _dio.get('/availability/dashboard');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getSchedule(String date, String category, {String? listingId}) async {
    final Map<String, dynamic> qParams = {
      'date': date,
      'category': category,
    };
    if (listingId != null && listingId.isNotEmpty) {
      qParams['listingId'] = listingId;
    }
    final r = await _dio.get('/availability/schedule', queryParameters: qParams);
    return r.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getCategoryInventory(String category) async {
    final r = await _dio.get('/availability/inventory', queryParameters: {
      'category': category,
    });
    return r.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createBlock(Map<String, dynamic> data) async {
    final r = await _dio.post('/availability/block', data: data);
    return r.data as Map<String, dynamic>;
  }
}
