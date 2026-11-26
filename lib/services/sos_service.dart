import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';

class SosService {
  SosService._();
  static final SosService instance = SosService._();

  Future<void> triggerSos({
    required List<String> emergencyContacts,
    String? userName,
    bool isArabic = true,
  }) async {
    final position = await _getCurrentPosition();
    final mapsLink = position != null
        ? 'https://maps.google.com/?q=${position.latitude},${position.longitude}'
        : (isArabic ? 'الموقع غير متاح' : 'Location unavailable');

    final message = isArabic
        ? '''
🚨 تنبيه طوارئ من ${userName ?? 'مستخدم نوفا سايت'}
أحتاج مساعدة.
📍 الموقع: $mapsLink
🕐 الوقت: ${DateTime.now().toString().substring(0, 19)}
'''
        : '''
🚨 EMERGENCY ALERT from ${userName ?? 'NovaSight user'}
I need help.
📍 Location: $mapsLink
🕐 Time: ${DateTime.now().toString().substring(0, 19)}
''';

    try {
      await Clipboard.setData(ClipboardData(text: message));
      await Share.share(
        message,
        subject: isArabic
            ? '🚨 طوارئ — نوفا سايت'
            : '🚨 Emergency — NovaSight',
      );
    } catch (_) {}
  }

  Future<Position?> _getCurrentPosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
    } catch (_) {
      return null;
    }
  }
}