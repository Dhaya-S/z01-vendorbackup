import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  static const googleApiKey = 'AIzaSyALDMYAfDXu-dDv5dXd6VuQCJCTsRPG4UY';

  final _dio = Dio();

  /// Requests location permissions and returns the current GPS coordinates.
  Future<Position> getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied, we cannot request permissions.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Reverse geocodes lat/long to a human-readable address.
  Future<Map<String, dynamic>> reverseGeocode(double lat, double lon) async {
    try {
      final response = await _dio.get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'latlng': '$lat,$lon',
          'key': googleApiKey,
        },
      );
      
      final data = response.data;
      if (data['status'] == 'OK') {
        final results = data['results'] as List<dynamic>;
        if (results.isNotEmpty) {
          return {
            'address': results.first['formatted_address'].toString(),
            'lat': lat,
            'lng': lon,
          };
        }
      }
      return {
        'address': 'Location API Error: ${data['status']} - ${data['error_message'] ?? 'Unknown'}',
        'lat': lat,
        'lng': lon,
      };
    } catch (e) {
      return {
        'address': 'Failed to fetch address. (${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)})',
        'lat': lat,
        'lng': lon,
      };
    }
  }

  /// Searches for places based on a query string via Google Places Autocomplete API.
  Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    if (query.trim().isEmpty) return [];
    
    try {
      final response = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json',
        queryParameters: {
          'input': query,
          'key': googleApiKey,
        },
      );
      
      final data = response.data;
      if (data['status'] == 'OK') {
        final List<dynamic> predictions = data['predictions'] ?? [];
        return predictions.map<Map<String, dynamic>>((place) {
          return {
            'address': place['description'].toString(),
            'place_id': place['place_id'].toString(),
          };
        }).toList();
      }
      return [];
    } catch (e) {
      throw Exception('Failed to search locations via Google Maps Autocomplete.');
    }
  }

  /// Fetches place details (lat/lng) using a place_id
  Future<Map<String, dynamic>> getPlaceDetails(String placeId, String address) async {
    try {
      final response = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/details/json',
        queryParameters: {
          'place_id': placeId,
          'fields': 'geometry',
          'key': googleApiKey,
        },
      );
      
      final data = response.data;
      if (data['status'] == 'OK') {
        final location = data['result']['geometry']['location'];
        return {
          'address': address,
          'lat': double.parse(location['lat'].toString()),
          'lng': double.parse(location['lng'].toString()),
        };
      }
      throw Exception('Failed to get location details.');
    } catch (e) {
      throw Exception('Failed to get location details from Google Maps.');
    }
  }
}
