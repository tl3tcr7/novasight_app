import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum FamilyAlertType { sos, obstacle, battery, location, arrival, info }

class FamilyAlert {
  final String id;
  final FamilyAlertType type;
  final String message;
  final DateTime time;

  FamilyAlert({
    required this.id,
    required this.type,
    required this.message,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'message': message,
    'time': time.toIso8601String(),
  };

  factory FamilyAlert.fromJson(Map<String, dynamic> json) => FamilyAlert(
    id: json['id'] as String,
    type: FamilyAlertType.values.firstWhere(
          (t) => t.name == json['type'],
      orElse: () => FamilyAlertType.info,
    ),
    message: json['message'] as String,
    time: DateTime.parse(json['time'] as String),
  );
}

class FamilyService extends ChangeNotifier {
  static const String _alertsKey = 'family_alerts';

  final List<FamilyAlert> _alerts = [];
  List<FamilyAlert> get alerts => List.unmodifiable(_alerts);

  // بيانات المستخدم (تحاكي اللي جاي من النظارة)
  LatLng _userLocation = const LatLng(30.0444, 31.2357);
  LatLng get userLocation => _userLocation;
  int _userBattery = 84;
  int get userBattery => _userBattery;
  bool _userOnline = true;
  bool get userOnline => _userOnline;
  DateTime _lastUpdate = DateTime.now();
  DateTime get lastUpdate => _lastUpdate;

  FamilyService() {
    _loadAlerts();
    _startMockUpdates();
  }

  void _startMockUpdates() {
    // محاكاة تحديثات كل 30 ثانية
    Timer.periodic(const Duration(seconds: 30), (_) {
      _userBattery = (_userBattery - 1).clamp(0, 100);
      _userLocation = LatLng(
        _userLocation.latitude + 0.0001,
        _userLocation.longitude + 0.0001,
      );
      _lastUpdate = DateTime.now();
      notifyListeners();
    });
  }

  Future<void> _loadAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_alertsKey);
    if (raw == null) return;
    // (اختياري: فك التشفير)
  }

  Future<void> _saveAlerts() async {
    // (اختياري)
  }

  void addAlert({
    required FamilyAlertType type,
    required String message,
  }) {
    _alerts.insert(
      0,
      FamilyAlert(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: type,
        message: message,
        time: DateTime.now(),
      ),
    );
    if (_alerts.length > 50) _alerts.removeLast();
    notifyListeners();
    _saveAlerts();
  }

  void updateUserLocation(LatLng newPos) {
    _userLocation = newPos;
    _lastUpdate = DateTime.now();
    notifyListeners();
  }

  void setUserOnline(bool online) {
    _userOnline = online;
    _lastUpdate = DateTime.now();
    notifyListeners();
  }

  String getTimeAgo() {
    final diff = DateTime.now().difference(_lastUpdate);
    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}s ago';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}min ago';
    } else {
      return '${diff.inHours}h ago';
    }
  }
}