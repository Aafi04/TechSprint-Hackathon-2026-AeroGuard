// FILE TO HANDLE THE WAQI SIDE
// ts is so slow on maps i almost gave up on this

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../secrets.dart';

class WaqiService {
  static const String baseUrl = 'https://api.waqi.info/feed';

  /// Fetch AQI for the given latitude/longitude and return a small map
  /// with `aqi`, `city`, `dominentpol` and `timestamp` when available.
  Future<Map<String, dynamic>> getAirQuality(double lat, double lng) async {
    final String url = '$baseUrl/geo:$lat;$lng/?token=${Secrets.waqiApiKey}';

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        // Attempt to decode JSON, which can throw a FormatException
        final data = json.decode(response.body);

        if (data['status'] == 'ok') {
          return {
            'aqi': data['data']['aqi'], // numeric AQI
            'city': data['data']['city']['name'], // station name
            'dominentpol': data['data']['dominentpol'], // e.g. "pm25"
            'timestamp': data['data']['time']['s'], // last update
          };
        } else {
          // Log API-level error (e.g., invalid token, quota exceeded)
          print("WaqiService: API status not 'ok' (${data['status']}) for URL: $url. Response: ${response.body}");
          return {}; // Return an empty map as a sensible default
        }
      } else {
        // Log HTTP error (e.g., 404, 500)
        print("WaqiService: HTTP error ${response.statusCode} for URL: $url. Body: ${response.body}");
        return {}; // Return an empty map as a sensible default
      }
    } on FormatException catch (e) {
      // Log JSON parsing errors
      print("WaqiService: JSON parsing error: $e for URL: $url.");
      return {}; // Return an empty map as a sensible default
    } catch (e) {
      // Catch any other exceptions (e.g., network errors, timeout)
      print("WaqiService: Network or unexpected error: $e for URL: $url");
      return {}; // Return an empty map as a sensible default
    }
  }
}