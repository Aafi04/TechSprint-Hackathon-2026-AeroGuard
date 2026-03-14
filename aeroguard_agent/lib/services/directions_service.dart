//FILE FOR GETTING ROUTES | One/Two

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import '../secrets.dart';

class DirectionsService {
  static const String _baseUrl =
      'https://maps.googleapis.com/maps/api/directions/json';

  // Fetch up to 2 route summaries (coordinates, distance, duration, etc.)
  Future<List<Map<String, dynamic>>> getDirections(
    LatLng origin,
    String destination,
  ) async {
    final String url =
        '$_baseUrl?origin=${origin.latitude},${origin.longitude}'
        '&destination=$destination'
        '&alternatives=true'
        '&key=${Secrets.googleMapsApiKey}';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        // Attempt to decode JSON, which can throw a FormatException
        final data = json.decode(response.body);
        List<Map<String, dynamic>> temp_routes = [];

        // Check if 'routes' key exists, is a List, and is not empty
        if (data != null && data['routes'] is List && (data['routes'] as List).isNotEmpty) {
          for (var route in (data['routes'] as List)) {
            final leg = route['legs'][0];
            final points = PolylinePoints.decodePolyline(
              route['overview_polyline']['points'],
            );
            final coords = points
                .map((p) => LatLng(p.latitude, p.longitude))
                .toList();

            temp_routes.add({
              'coordinates': coords,
              'distance': leg['distance']['text'],
              'duration': leg['duration']['text'],
              'duration_value':
                  leg['duration']['value'], // Critical for sorting
              'end_address': leg['end_address'],
              'summary': route['summary'],
              'end_location': {
                'lat': leg['end_location']['lat'],
                'lng': leg['end_location']['lng'],
              },
            });
          }

          // Had to sort by duration value so the fastest route is first, if there are 2
          temp_routes.sort(
            (a, b) => (a['duration_value'] as int).compareTo(
              b['duration_value'] as int,
            ),
          );

          return temp_routes.take(2).toList();
        } else {
          // Log case where API returns no routes or malformed data
          print("DirectionsService: No routes found or malformed 'routes' field for URL: $url. Response: ${response.body}");
          return []; // Return an empty list as a sensible default
        }
      } else {
        // Log HTTP error (e.g., 404, 500)
        print("DirectionsService: HTTP error ${response.statusCode} for URL: $url. Body: ${response.body}");
        return []; // Return an empty list as a sensible default
      }
    } on FormatException catch (e) {
      // Log JSON parsing errors
      print("DirectionsService: JSON parsing error: $e for URL: $url.");
      return []; // Return an empty list as a sensible default
    } catch (e) {
      // Catch any other exceptions (e.g., network errors, timeout)
      print("DirectionsService: Network or unexpected error: $e for URL: $url");
      return []; // Return an empty list as a sensible default
    }
  }
}