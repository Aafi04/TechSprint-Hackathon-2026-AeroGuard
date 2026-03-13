// FILE TO HANDLE THE WAQI SIDE
// ts is so slow on maps i almost gave up on this

import 'dart:convert';
import 'package:http/http.dart' as http;
// Removed: import '../secrets.dart'; // WAQI API key is no longer stored client-side

/// Custom exception for WaqiService errors.
class WaqiServiceException implements Exception {
  final String message;
  WaqiServiceException(this.message);

  @override
  String toString() => 'WaqiServiceException: $message';
}

class WaqiService {
  // Use a secure backend proxy endpoint instead of the public WAQI API.
  // This URL should point to your server-side proxy that manages the WAQI API key.
  static const String _proxyBaseUrl = 'https://aeroguard-backend.com/api/waqi';

  /// Fetch AQI for the given latitude/longitude from a secure backend proxy.
  /// The API key is managed by the backend proxy and is not exposed client-side.
  /// Returns a map with `aqi`, `city`, `dominentpol` and `timestamp` when available.
  /// Throws [WaqiServiceException] on various errors (HTTP status, malformed JSON, missing data).
  Future<Map<String, dynamic>> getAirQuality(double lat, double lng) async {
    // The backend proxy will handle the API key. Client only sends lat/lng.
    final String url = '$_proxyBaseUrl?lat=$lat&lng=$lng';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode != 200) {
        throw WaqiServiceException('Failed to fetch AQI: HTTP ${response.statusCode}');
      }

      final data = json.decode(response.body); // This might throw FormatException

      if (data['status'] != 'ok') {
        throw WaqiServiceException('WAQI proxy returned status: ${data['status']}');
      }

      final dynamic aqiData = data['data'];
      if (aqiData == null) {
        throw WaqiServiceException('Missing "data" field in WAQI response from proxy');
      }

      final int? aqi = aqiData['aqi'] is int ? aqiData['aqi'] as int : null;
      if (aqi == null) {
        throw WaqiServiceException('Missing or invalid "aqi" field in WAQI response');
      }

      final String? cityName = aqiData['city']?['name'] as String?;
      if (cityName == null) {
        throw WaqiServiceException('Missing "city.name" field in WAQI response');
      }

      final String? dominentpol = aqiData['dominentpol'] as String?;
      if (dominentpol == null) {
        throw WaqiServiceException('Missing "dominentpol" field in WAQI response');
      }

      final String? timestamp = aqiData['time']?['s'] as String?;
      if (timestamp == null) {
        throw WaqiServiceException('Missing "time.s" field in WAQI response');
      }

      return {
        'aqi': aqi,
        'city': cityName,
        'dominentpol': dominentpol,
        'timestamp': timestamp,
      };
    } on FormatException catch (e) {
      throw WaqiServiceException('Malformed JSON response from proxy: $e');
    } catch (e) {
      // Catch any other unexpected errors during HTTP request or processing
      throw WaqiServiceException('An unexpected error occurred while fetching AQI: $e');
    }
  }
}