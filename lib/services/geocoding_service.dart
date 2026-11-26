import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class GeocodingService {
  GeocodingService._();

  static const String _searchUrl = 'https://nominatim.openstreetmap.org/search';
  static const String _reverseUrl = 'https://nominatim.openstreetmap.org/reverse';

  static const Map<String, String> _headers = {
    'User-Agent': 'NovaSight/1.0 (contact@novasight.app)',
    'Accept': 'application/json',
  };

  static Future<LatLng?> searchPlace(String query) async {
    try {
      final uri = Uri.parse('$_searchUrl?q=${Uri.encodeComponent(query)}&format=json&limit=1&countrycodes=eg');
      final res = await http.get(uri, headers: _headers);
      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body) as List;
      if (data.isEmpty) return null;

      final first = data.first;
      return LatLng(double.parse(first['lat'].toString()), double.parse(first['lon'].toString()));
    } catch (_) {
      return null;
    }
  }

  static Future<String?> reverseGeocode(LatLng point) async {
    try {
      final uri = Uri.parse('$_reverseUrl?lat=${point.latitude}&lon=${point.longitude}&format=json');
      final res = await http.get(uri, headers: _headers);
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body);
      return data['display_name'] as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<RouteResult?> getWalkingRoute(LatLng start, LatLng end) async {
    try {
      final url = 'https://router.project-osrm.org/route/v1/foot/'
          '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
          '?overview=full&geometries=geojson&steps=true';
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['code'] == 'Ok' && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final coords = route['geometry']['coordinates'] as List;
          final points = coords.map<LatLng>((c) => LatLng(c[1] as double, c[0] as double)).toList();
          final distance = (route['distance'] as num).toDouble();
          final duration = (route['duration'] as num).toDouble();

          final steps = <String>[];
          if (route['legs'] != null && (route['legs'] as List).isNotEmpty) {
            final legSteps = route['legs'][0]['steps'] as List;
            for (var s in legSteps) {
              final name = s['name']?.toString() ?? '';
              if (name.isNotEmpty) steps.add(name);
            }
          }
          return RouteResult(points: points, distanceMeters: distance, durationSeconds: duration, steps: steps);
        }
      }
    } catch (_) {}

    return RouteResult(
      points: [start, end],
      distanceMeters: const Distance().as(LengthUnit.Meter, start, end),
      durationSeconds: const Distance().as(LengthUnit.Meter, start, end) / 1.4,
      steps: [],
    );
  }
}

class RouteResult {
  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final List<String> steps;

  const RouteResult({required this.points, required this.distanceMeters, required this.durationSeconds, required this.steps});
}