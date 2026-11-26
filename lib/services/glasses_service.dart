import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GlassesDevice {
  final BluetoothDevice? device;
  final String name;
  final int rssi;
  final bool isConnected;
  final bool isDemo;

  const GlassesDevice({
    required this.device,
    required this.name,
    required this.rssi,
    required this.isConnected,
    this.isDemo = false,
  });

  GlassesDevice copyWith({int? rssi, bool? isConnected}) => GlassesDevice(
    device: device,
    name: name,
    rssi: rssi ?? this.rssi,
    isConnected: isConnected ?? this.isConnected,
    isDemo: isDemo,
  );
}

class GlassesService extends ChangeNotifier {
  final List<GlassesDevice> _found = [];
  GlassesDevice? _connected;
  bool _isScanning = false;
  String? _lastConnectedName;
  StreamSubscription? _scanSub;
  StreamSubscription? _connSub;

  static const String _prefKey = 'last_glasses_name';

  GlassesService() {
    _loadLastConnected();
  }

  List<GlassesDevice> get found => List.unmodifiable(_found);
  GlassesDevice? get connected => _connected;
  bool get isScanning => _isScanning;
  bool get isConnected => _connected != null;
  bool get isDemoMode => _connected?.isDemo ?? false;
  String? get lastConnectedName => _lastConnectedName;

  Future<void> _loadLastConnected() async {
    final prefs = await SharedPreferences.getInstance();
    _lastConnectedName = prefs.getString(_prefKey);
    notifyListeners();
  }

  Future<void> _saveLastConnected(String name) async {
    _lastConnectedName = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, name);
  }

  // ── Demo Mode ─────────────────────────────────────────────────────────────

  void addDemoDevice() {
    if (_found.any((d) => d.name == 'NovaSight Gen 3 (Demo)')) return;
    _found.insert(
      0,
      const GlassesDevice(
        device: null,
        name: 'NovaSight Gen 3 (Demo)',
        rssi: -45,
        isConnected: false,
        isDemo: true,
      ),
    );
    notifyListeners();
  }

  Future<bool> connectDemo() async {
    await Future.delayed(const Duration(seconds: 1));
    _connected = const GlassesDevice(
      device: null,
      name: 'NovaSight Gen 3 (Demo)',
      rssi: -45,
      isConnected: true,
      isDemo: true,
    );
    await _saveLastConnected('NovaSight Gen 3 (Demo)');
    notifyListeners();
    return true;
  }

  // ── Scan ──────────────────────────────────────────────────────────────────

  Future<void> startScan() async {
    if (_isScanning) return;
    _found.clear();
    _isScanning = true;
    notifyListeners();

    try {
      final supported = await FlutterBluePlus.isSupported;
      if (!supported) {
        addDemoDevice();
        _isScanning = false;
        notifyListeners();
        return;
      }

      _scanSub?.cancel();
      _scanSub = FlutterBluePlus.scanResults.listen((results) {
        for (final r in results) {
          final name = r.device.platformName.isNotEmpty
              ? r.device.platformName
              : (r.advertisementData.advName.isNotEmpty
              ? r.advertisementData.advName
              : 'Unknown');

          final idx = _found.indexWhere(
                  (d) => d.device?.remoteId == r.device.remoteId);

          final item = GlassesDevice(
            device: r.device,
            name: name,
            rssi: r.rssi,
            isConnected:
            _connected?.device?.remoteId == r.device.remoteId,
            isDemo: false,
          );

          if (idx == -1) {
            _found.add(item);
          } else {
            _found[idx] = item;
          }
        }
        notifyListeners();
      });

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));
      await FlutterBluePlus.isScanning.where((v) => !v).first;

      if (_found.isEmpty) {
        addDemoDevice();
      }
    } catch (_) {
      addDemoDevice();
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
    _scanSub?.cancel();
    _isScanning = false;
    notifyListeners();
  }

  Future<bool> connect(GlassesDevice g) async {
    if (g.device == null) {
      return await connectDemo();
    }

    try {
      await FlutterBluePlus.stopScan();
      await g.device!.connect(timeout: const Duration(seconds: 15));
      _connected = g.copyWith(isConnected: true);
      await _saveLastConnected(g.name);
      notifyListeners();

      _connSub?.cancel();
      _connSub = g.device!.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _connected = null;
          notifyListeners();
        }
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      if (_connected?.device != null) {
        await _connected!.device!.disconnect();
      }
    } catch (_) {}
    _connSub?.cancel();
    _connected = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _connSub?.cancel();
    super.dispose();
  }
}