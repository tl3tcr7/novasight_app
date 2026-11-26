import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationService extends ChangeNotifier {
  LatLng? _currentPosition;
  double? _currentHeading;
  double? _currentSpeed;
  bool _isLoading = false;
  String? _error;
  StreamSubscription<Position>? _positionStream;

  LatLng? get currentPosition => _currentPosition;
  double? get currentHeading => _currentHeading;
  double? get currentSpeed => _currentSpeed;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasPosition => _currentPosition != null;

  LocationService() {
    _init();
  }

  Future<void> _init() async {
    await _checkPermission();
    if (_error == null) {
      await getCurrentPosition();
      _startStream();
    }
  }

  Future<bool> _checkPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _error = 'Location services are disabled';
        notifyListeners();
        return false;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _error = 'Location permission denied';
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  Future<void> getCurrentPosition() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 10),
      );
      _currentPosition = LatLng(position.latitude, position.longitude);
      if (position.heading >= 0) _currentHeading = position.heading;
      if (position.speed >= 0) _currentSpeed = position.speed;
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  void _startStream() {
    _positionStream?.cancel();
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 2,
    );

    _positionStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((position) {
      _currentPosition = LatLng(position.latitude, position.longitude);
      if (position.heading >= 0) _currentHeading = position.heading;
      if (position.speed >= 0) _currentSpeed = position.speed;
      notifyListeners();
    }, onError: (_) {});
  }

  static double calculateDistance(LatLng from, LatLng to) {
    return Geolocator.distanceBetween(from.latitude, from.longitude, to.latitude, to.longitude);
  }

  static double calculateBearing(LatLng from, LatLng to) {
    final bearing = Geolocator.bearingBetween(from.latitude, from.longitude, to.latitude, to.longitude);
    return (bearing + 360) % 360;
  }

  static String getTurnInstruction({required double userHeading, required double targetBearing, required double distanceMeters}) {
    var diff = (targetBearing - userHeading) % 360;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;

    final distStr = distanceMeters < 10 ? 'بضع خطوات' : '${distanceMeters.round()} متراً';

    if (diff.abs() <= 25) return 'سر للأمام مباشرة لمسافة $distStr';
    if (diff > 25 && diff <= 65) return 'انحرف يميناً قليلاً وسر $distStr';
    if (diff > 65 && diff <= 120) return 'انعطف يميناً وسر $distStr';
    if (diff > 120) return 'استدر للخلف جهة اليمين';
    if (diff < -25 && diff >= -65) return 'انحرف يساراً قليلاً وسر $distStr';
    if (diff < -65 && diff >= -120) return 'انعطف يساراً وسر $distStr';
    return 'استدر للخلف جهة اليسار';
  }

  static double minDistanceToPolyline(LatLng point, List<LatLng> polyline) {
    if (polyline.isEmpty) return 0.0;
    if (polyline.length == 1) return calculateDistance(point, polyline.first);

    double minDistance = double.infinity;
    for (int i = 0; i < polyline.length - 1; i++) {
      final d = _distToSegment(point, polyline[i], polyline[i + 1]);
      if (d < minDistance) minDistance = d;
    }
    return minDistance;
  }

  static double _distToSegment(LatLng p, LatLng v, LatLng w) {
    final l2 = math.pow(v.latitude - w.latitude, 2) + math.pow(v.longitude - w.longitude, 2);
    if (l2 == 0) return calculateDistance(p, v);

    final t = ((p.latitude - v.latitude) * (w.latitude - v.latitude) + (p.longitude - v.longitude) * (w.longitude - v.longitude)) / l2;
    final clampedT = t.clamp(0.0, 1.0);

    final projection = LatLng(v.latitude + clampedT * (w.latitude - v.latitude), v.longitude + clampedT * (w.longitude - v.longitude));
    return calculateDistance(p, projection);
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }
}