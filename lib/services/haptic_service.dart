import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

class HapticService extends ChangeNotifier {
  HapticService._();
  static final HapticService instance = HapticService._();

  bool _hasVibrator = false;
  bool _initialized = false;
  bool _enabled = true;

  bool get hasVibrator => _hasVibrator;
  bool get isEnabled => _enabled;

  Future<void> init() async {
    if (_initialized) return;
    try {
      final has = await Vibration.hasVibrator();
      _hasVibrator = has == true;
    } catch (_) {
      _hasVibrator = false;
    }
    _initialized = true;
    notifyListeners();
  }

  void setEnabled(bool value) {
    _enabled = value;
    notifyListeners();
  }

  Future<void> rightPulse() async {
    if (!_enabled || !_hasVibrator) return;
    try { await Vibration.vibrate(pattern: [0, 80, 60, 80]); } catch (_) {}
  }

  Future<void> leftPulse() async {
    if (!_enabled || !_hasVibrator) return;
    try { await Vibration.vibrate(duration: 300); } catch (_) {}
  }

  Future<void> forwardPulse() async {
    if (!_enabled || !_hasVibrator) return;
    try { await Vibration.vibrate(duration: 100); } catch (_) {}
  }

  Future<void> dangerPulse() async {
    if (!_enabled || !_hasVibrator) return;
    try { await Vibration.vibrate(pattern: [0, 150, 80, 150, 80, 150]); } catch (_) {}
  }

  Future<void> successPulse() async {
    if (!_enabled || !_hasVibrator) return;
    try { await Vibration.vibrate(pattern: [0, 50, 30, 50, 30, 100]); } catch (_) {}
  }
}