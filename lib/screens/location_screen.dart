import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vibration/vibration.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/pulse_ring.dart';
import '../widgets/section_tag.dart';
import '../utils/map_launcher.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';

enum NavStatus { idle, initializing, navigating, obstacle, arrived }

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  NavStatus _status = NavStatus.idle;
  final TextEditingController _toController = TextEditingController();

  LatLng? _fromPoint;
  LatLng? _toPoint;
  String? _toName;
  bool _isSearching = false;
  double? _distanceKm;
  int? _etaMinutes;
  final MapController _mapController = MapController();

  List<LatLng> _routePoints = [];
  final FlutterTts _tts = FlutterTts();

  DateTime _lastNavPromptTime = DateTime.now().subtract(const Duration(seconds: 10));
  String _lastSpokenGuidance = '';
  bool _isRecalculatingRoute = false;
  LatLng? _lastEvaluatedPos;
  double _currentHeading = 0.0;

  @override
  void initState() {
    super.initState();
    _initTts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pos = context.read<LocationService>().currentPosition;
      if (pos != null) {
        setState(() {
          _fromPoint = pos;
        });
      }
    });
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('ar');
      await _tts.setSpeechRate(0.60);
      await _tts.setVolume(1.0);
    } catch (_) {}
  }

  @override
  void dispose() {
    _toController.dispose();
    _tts.stop();
    Vibration.cancel();
    super.dispose();
  }

  Future<void> _searchTo(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _isSearching = true);
    final point = await GeocodingService.searchPlace(query);
    if (!mounted) return;
    setState(() {
      _isSearching = false;
      if (point != null) {
        _toPoint = point;
        _toName = query;
      }
    });
    if (point == null) {
      _showSnack("المكان غير موجود: $query", AppTheme.danger);
    } else {
      await _recalcRoute();
      _fitBounds();
    }
  }

  Future<void> _quickNavigateTo(String placeQuery, String arabicLabel) async {
    final locationService = context.read<LocationService>();
    final userPos = locationService.currentPosition ?? _fromPoint;
    if (userPos == null) {
      _showSnack('برجاء تفعيل الـ GPS أولاً لتحديد موقعك', AppTheme.warning);
      return;
    }

    setState(() {
      _fromPoint = userPos;
      _toName = arabicLabel;
      _toController.text = arabicLabel;
      _isSearching = true;
    });

    final target = await GeocodingService.searchPlace(placeQuery);
    if (!mounted) return;
    setState(() => _isSearching = false);

    if (target != null) {
      setState(() => _toPoint = target);
      await _recalcRoute();
      _fitBounds();
    } else {
      _showSnack("لم يتم العثور على $arabicLabel قريب منك", AppTheme.warning);
    }
  }

  Future<void> _recalcRoute() async {
    if (_fromPoint == null || _toPoint == null) {
      _distanceKm = null;
      _etaMinutes = null;
      _routePoints.clear();
      return;
    }

    final routeResult = await GeocodingService.getWalkingRoute(_fromPoint!, _toPoint!);
    if (!mounted) return;

    if (routeResult != null) {
      setState(() {
        _routePoints = routeResult.points;
        _distanceKm = routeResult.distanceMeters / 1000;
        _etaMinutes = math.max(1, (routeResult.durationSeconds / 60).round());
      });

      final meters = routeResult.distanceMeters.round();
      final l10n = AppLocalizations.of(context);
      final text = l10n.isArabic
          ? "تم رسم مسار المشي إلى ${_toName ?? 'الوجهة'}. المسافة $meters متراً، وتستغرق حوالي $_etaMinutes دقائق."
          : "Walking path calculated to ${_toName ?? 'destination'}. Distance is $meters meters, taking about $_etaMinutes minutes.";
      await _tts.speak(text);
    }
  }

  void _fitBounds() {
    if (_fromPoint == null || _toPoint == null) {
      final p = _fromPoint ?? _toPoint;
      if (p != null) _mapController.move(p, 13);
      return;
    }
    final bounds = LatLngBounds.fromPoints([_fromPoint!, _toPoint!]);
    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(60)),
    );
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.card,
        content: Text(msg, style: GoogleFonts.cairo(fontSize: 13, color: color)),
      ),
    );
  }

  void _startNavigation() {
    if (_toPoint == null) {
      _showSnack('برجاء تحديد وجهتك أولاً للبدء', AppTheme.warning);
      return;
    }
    setState(() => _status = NavStatus.initializing);
    final dest = _toName ?? 'الوجهة';
    _tts.speak("بدأ الإرشاد الملاحي الصوتي إلى $dest. سر بأمان.");
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() => _status = NavStatus.navigating);
        _fitBounds();
      }
    });
  }

  void _handleLiveNavigationUpdate(LatLng userPos, double? heading) {
    if (_status != NavStatus.navigating || _toPoint == null) return;

    if (heading != null) _currentHeading = heading;

    final distToTarget = LocationService.calculateDistance(userPos, _toPoint!);
    if (distToTarget <= 8.0) {
      setState(() => _status = NavStatus.arrived);
      _tts.speak("لقد وصلت إلى وجهتك بسلام!");
      return;
    }

    if (_lastEvaluatedPos != null && LocationService.calculateDistance(_lastEvaluatedPos!, userPos) < 1.5) {
      return;
    }
    _lastEvaluatedPos = userPos;

    if (_routePoints.length >= 2) {
      final offRouteDistance = LocationService.minDistanceToPolyline(userPos, _routePoints);
      if (offRouteDistance > 25.0 && !_isRecalculatingRoute) {
        _isRecalculatingRoute = true;
        _tts.speak("انحرفت عن المسار، جارٍ إعادة ضبط الطريق.");
        _recalcRouteFrom(userPos).whenComplete(() => _isRecalculatingRoute = false);
        return;
      }
    }

    if (_routePoints.isNotEmpty) {
      int nearestIdx = 0;
      double minD = double.infinity;
      for (int i = 0; i < _routePoints.length; i++) {
        final d = LocationService.calculateDistance(userPos, _routePoints[i]);
        if (d < minD) { minD = d; nearestIdx = i; }
      }

      final nextIdx = math.min(nearestIdx + 1, _routePoints.length - 1);
      final nextTarget = _routePoints[nextIdx];
      final targetBearing = LocationService.calculateBearing(userPos, nextTarget);
      final distToNext = LocationService.calculateDistance(userPos, nextTarget);

      final userHeading = heading ?? targetBearing;
      final guidance = LocationService.getTurnInstruction(
        userHeading: userHeading,
        targetBearing: targetBearing,
        distanceMeters: distToNext,
      );

      final now = DateTime.now();
      if (guidance != _lastSpokenGuidance || now.difference(_lastNavPromptTime).inSeconds >= 10) {
        _lastSpokenGuidance = guidance;
        _lastNavPromptTime = now;
        _tts.speak(guidance);
      }
    }
  }

  Future<void> _recalcRouteFrom(LatLng userPos) async {
    if (_toPoint == null) return;
    final routeResult = await GeocodingService.getWalkingRoute(userPos, _toPoint!);
    if (!mounted || routeResult == null) return;
    setState(() {
      _fromPoint = userPos;
      _routePoints = routeResult.points;
      _distanceKm = routeResult.distanceMeters / 1000;
      _etaMinutes = math.max(1, (routeResult.durationSeconds / 60).round());
    });
    _fitBounds();
  }

  void _openExternal() {
    if (_toPoint != null) {
      MapLauncher.openDirectionsCoords(
        destLat: _toPoint!.latitude,
        destLng: _toPoint!.longitude,
        label: _toName ?? 'Destination',
      );
    } else {
      _showSnack('اختر وجهة أولاً', AppTheme.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final locationService = context.watch<LocationService>();
    final userPos = locationService.currentPosition;

    if (userPos != null) {
      _fromPoint ??= userPos;
      if (_status == NavStatus.navigating) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleLiveNavigationUpdate(userPos, locationService.currentHeading);
        });
      }
    }

    double? arrowAngle;
    LatLng? arrowPoint;
    if (_fromPoint != null && _toPoint != null) {
      final mid = LatLng(
        (_fromPoint!.latitude + _toPoint!.latitude) / 2,
        (_fromPoint!.longitude + _toPoint!.longitude) / 2,
      );
      arrowPoint = mid;
      final dy = _toPoint!.latitude - _fromPoint!.latitude;
      final dx = _toPoint!.longitude - _fromPoint!.longitude;
      arrowAngle = math.atan2(dy, dx);
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              SectionTag(l10n.navigationModule),
              const SizedBox(height: 6),
              SectionHeading(l10n.gpsNavigation),
              const SizedBox(height: 20),
              _buildSearchCard(l10n),
              const SizedBox(height: 16),
              _buildRouteInfoBar(l10n),
              const SizedBox(height: 16),
              _buildMapView(userPos, arrowAngle, arrowPoint),
              const SizedBox(height: 16),
              _buildStatusCard(l10n),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRouteInfoBar(AppLocalizations l10n) {
    final hasRoute = _distanceKm != null && _etaMinutes != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          _infoChip(
            icon: Icons.straighten,
            label: l10n.distance,
            value: hasRoute ? '${_distanceKm!.toStringAsFixed(1)} km' : '—',
            color: AppTheme.primary,
          ),
          Container(width: 1, height: 32, margin: const EdgeInsets.symmetric(horizontal: 10), color: AppTheme.border),
          _infoChip(
            icon: Icons.access_time,
            label: l10n.eta,
            value: hasRoute ? '$_etaMinutes min' : '—',
            color: AppTheme.accent,
          ),
          Container(width: 1, height: 32, margin: const EdgeInsets.symmetric(horizontal: 10), color: AppTheme.border),
          _infoChip(
            icon: Icons.flag,
            label: "الوجهة",
            value: _toName != null ? (_toName!.length > 10 ? '${_toName!.substring(0, 10)}..' : _toName!) : '—',
            color: AppTheme.foreground,
          ),
        ],
      ),
    );
  }

  Widget _infoChip({required IconData icon, required String label, required String value, required Color color}) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.cairo(fontSize: 10, color: AppTheme.mutedForeground)),
          const SizedBox(height: 2),
          Text(value, style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildSearchCard(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.planRoute, style: GoogleFonts.cairo(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Text("أقرب أماكن ليك (GPS)", style: GoogleFonts.cairo(fontSize: 11, color: AppTheme.mutedForeground)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _quickSpotChip(icon: Icons.local_pharmacy, label: "صيدلية", color: Colors.greenAccent, onTap: () => _quickNavigateTo('pharmacy', 'صيدلية')),
                const SizedBox(width: 8),
                _quickSpotChip(icon: Icons.local_hospital, label: "مستشفى", color: Colors.redAccent, onTap: () => _quickNavigateTo('hospital', 'مستشفى')),
                const SizedBox(width: 8),
                _quickSpotChip(icon: Icons.directions_bus, label: "مواصلات", color: Colors.orangeAccent, onTap: () => _quickNavigateTo('bus station', 'محطة مواصلات')),
                const SizedBox(width: 8),
                _quickSpotChip(icon: Icons.restaurant, label: "مطعم", color: Colors.amber, onTap: () => _quickNavigateTo('restaurant', 'مطعم')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          TextField(
            controller: _toController,
            style: GoogleFonts.cairo(color: AppTheme.foreground, fontSize: 14),
            decoration: InputDecoration(
              hintText: l10n.toHint,
              hintStyle: GoogleFonts.cairo(color: AppTheme.mutedForeground, fontSize: 13),
              filled: true,
              fillColor: AppTheme.secondary,
              prefixIcon: const Icon(Icons.search, color: AppTheme.primary, size: 20),
              suffixIcon: _isSearching
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primary,
                        ),
                      ),
                    )
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onSubmitted: (v) => _searchTo(v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.black),
                  icon: const Icon(Icons.directions),
                  label: Text("ابدأ المسار", style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                  onPressed: _startNavigation,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(backgroundColor: AppTheme.secondary),
                icon: const Icon(Icons.map, color: AppTheme.accent),
                tooltip: "فتح في خرائط جوجل",
                onPressed: _openExternal,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickSpotChip({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _buildMapView(LatLng? userPos, double? arrowAngle, LatLng? arrowPoint) {
    final initialCenter = userPos ?? const LatLng(30.0444, 31.2357);

    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 15,
              backgroundColor: AppTheme.card,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.novasight.app',
                maxZoom: 19,
              ),
              if (_fromPoint != null && _toPoint != null)
                PolylineLayer(
                  polylines: [
                    Polyline(points: _routePoints.isNotEmpty ? _routePoints : [_fromPoint!, _toPoint!], strokeWidth: 8, color: AppTheme.primary.withValues(alpha: 0.35)),
                    Polyline(points: _routePoints.isNotEmpty ? _routePoints : [_fromPoint!, _toPoint!], strokeWidth: 4, color: AppTheme.accent),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (userPos != null)
                    Marker(
                      point: userPos,
                      width: 30,
                      height: 30,
                      child: Transform.rotate(
                        angle: _currentHeading * math.pi / 180,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.primary,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const Icon(Icons.navigation, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  if (_fromPoint != null)
                    Marker(point: _fromPoint!, width: 40, height: 40, child: _marker(AppTheme.accent, Icons.trip_origin, 'START')),
                  if (_toPoint != null)
                    Marker(point: _toPoint!, width: 40, height: 40, child: _marker(AppTheme.danger, Icons.location_on, 'END')),
                  if (arrowAngle != null && arrowPoint != null)
                    Marker(
                      point: arrowPoint,
                      width: 40,
                      height: 40,
                      child: Transform.rotate(
                        angle: arrowAngle - math.pi / 2,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black87,
                            border: Border.all(color: AppTheme.accent, width: 2),
                          ),
                          child: const Icon(Icons.arrow_upward, color: AppTheme.accent, size: 20),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 12, left: 12, right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  const PulseRing(size: 5),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _toName ?? "ابحث عن وجهة للبدء",
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _marker(Color color, IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30, height: 30,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.3), border: Border.all(color: color, width: 2)),
          child: Icon(icon, color: color, size: 16),
        ),
      ],
    );
  }

  Widget _buildStatusCard(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              PulseRing(color: _status == NavStatus.arrived ? AppTheme.accent : AppTheme.primary, size: 6),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SYSTEM STATUS', style: GoogleFonts.cairo(fontSize: 10, color: AppTheme.mutedForeground)),
                    Text(
                      _status == NavStatus.idle ? "في الانتظار" :
                      _status == NavStatus.initializing ? "جاري التهيئة..." :
                      _status == NavStatus.navigating ? "ملاحة جارية..." :
                      _status == NavStatus.arrived ? "وصلت للوجهة!" : "في الطريق",
                      style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: _status == NavStatus.arrived ? AppTheme.accent : AppTheme.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}