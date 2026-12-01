import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/vision_service.dart';
import 'package:permission_handler/permission_handler.dart';

class LiveDetectionScreen extends StatefulWidget {
  const LiveDetectionScreen({super.key});

  @override
  State<LiveDetectionScreen> createState() => _LiveDetectionScreenState();
}

class _LiveDetectionScreenState extends State<LiveDetectionScreen>
    with SingleTickerProviderStateMixin {
  CameraController? _camera;
  List<DetectionResult> _detections = [];
  bool _ready = false;
  bool _torch = false;
  bool _muted = false;
  bool _streaming = false;
  bool _busy = false;
  String? _error;
  String _status = 'جاري مسح المسار...';
  int _latency = 0;
  int _fps = 0;
  int _framesInSecond = 0;
  DateTime _fpsTimerStart = DateTime.now();
  int _emptyFrames = 0;

  late final AnimationController _pulse;

  DetectionResult? get _closest =>
      _detections.isEmpty ? null : _detections.first;
  bool get _critical => (_closest?.distanceMeters ?? 99) <= 1.5;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _start();
  }

  void _updateFps() {
    _framesInSecond++;
    final now = DateTime.now();
    final elapsedMs = now.difference(_fpsTimerStart).inMilliseconds;
    if (elapsedMs >= 1000) {
      _fps = (_framesInSecond * 1000 / elapsedMs).round();
      _framesInSecond = 0;
      _fpsTimerStart = now;
    }
  }

  Future<void> _start() async {
    await VisionService.instance.init();
    if (!mounted) return;
    if (!VisionService.instance.isModelLoaded) {
      setState(() =>
      _error = 'تعذر تحميل الموديل. تأكد من وجود best.tflite و labels.txt');
      return;
    }
    await _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      // --- الكود الجديد اللي هنضيفه عشان نطلب الصلاحية ---
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        setState(() => _error = 'محتاجين صلاحية الكاميرا عشان تشتغل');
        return;
      }
      // ---------------------------------------------------

      // الكود القديم بتاعك (سيبه زي ما هو)
      final cams = await availableCameras();
      if (cams.isEmpty) {
        setState(() => _error = 'لا توجد كاميرا متاحة');
        return;
      }

      // ... باقي الكود بتاعك
      final back = cams.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );
      final ctrl = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      _camera = ctrl;
      await ctrl.initialize();
      try {
        await ctrl.setFocusMode(FocusMode.auto);
        await ctrl.setExposureMode(ExposureMode.auto);
      } catch (_) {}
      if (!mounted) return;
      setState(() => _ready = true);
      await ctrl.startImageStream(_onFrame);
      _streaming = true;
    } catch (e) {
      debugPrint('Camera init error: $e');
      if (mounted) {
        setState(() => _error = 'تعذر تشغيل الكاميرا. تأكد من الصلاحيات');
      }
    }
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_busy || !mounted) return;
    _busy = true;
    try {
      final results = await VisionService.instance.processCameraImage(
        image,
        sensorOrientation: _camera?.description.sensorOrientation ?? 90,
      );
      if (!mounted) return;

      if (results.isNotEmpty) {
        _emptyFrames = 0;
        final f = results.first;
        setState(() {
          _detections = results;
          _latency = VisionService.instance.lastLatencyMs;
          _updateFps();
          if (results.length == 1) {
            _status = f.direction == 'أمامك'
                ? 'قدامك ${f.label} (${f.distanceMeters.toStringAsFixed(1)}م)'
                : '${f.label} على ${f.direction} (${f.distanceMeters.toStringAsFixed(1)}م)';
          } else {
            _status = results
                .take(3)
                .map((r) => '${r.label} (${r.direction})')
                .join('، ');
          }
        });
        if (!_muted) {
          VisionService.instance.triggerAlertsForAll(results);
        }
      } else {
        // لا نمسح المربعات فورًا لتجنب الوميض: نستنى 3 فريمات فاضية
        _emptyFrames++;
        if (_emptyFrames >= 3 && _detections.isNotEmpty) {
          setState(() {
            _detections = [];
            _status = 'المسار مفتوح';
          });
        } else if (_detections.isEmpty && _status == 'جاري مسح المسار...') {
          // نفضل على الحالة الأولية
        }
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _toggleTorch() async {
    final c = _camera;
    if (c == null || !c.value.isInitialized) return;
    try {
      final next = !_torch;
      await c.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      setState(() => _torch = next);
    } catch (e) {
      debugPrint('Torch error: $e');
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    final c = _camera;
    _camera = null;
    () async {
      try {
        if (_streaming && c != null && c.value.isStreamingImages) {
          await c.stopImageStream();
        }
      } catch (_) {}
      await c?.dispose();
    }();
    VisionService.instance.dispose();
    super.dispose();
  }

  // ───────────────────────── UI ─────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _buildAppBar(),
      body: _error != null ? _buildError() : _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.background,
      elevation: 0,
      centerTitle: true,
      title: Text(
        'SafePath • المساعد البصري',
        style: GoogleFonts.cairo(
          color: AppTheme.foreground,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'الكشاف',
          icon: Icon(
            _torch ? Icons.flash_on : Icons.flash_off,
            color: _torch ? AppTheme.warning : AppTheme.secondaryFg,
          ),
          onPressed: _toggleTorch,
        ),
        IconButton(
          tooltip: 'كتم التنبيهات',
          icon: Icon(
            _muted ? Icons.volume_off : Icons.volume_up,
            color: _muted ? AppTheme.danger : AppTheme.accent,
          ),
          onPressed: () => setState(() => _muted = !_muted),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final c = _camera;
    if (!_ready || c == null || !c.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    // الصورة المحللة بعد التدوير = بورتريه، فنسبتها width/height
    final previewAspect = 1 / c.value.aspectRatio;

    return Stack(
      fit: StackFit.expand,
      children: [
        // المعاينة + المربعات بنفس النسبة بالظبط
        Center(
          child: AspectRatio(
            aspectRatio: previewAspect,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CameraPreview(c),
                CustomPaint(painter: _BoxPainter(_detections)),
              ],
            ),
          ),
        ),

        // إطار أحمر وامض وقت الخطر
        if (_critical)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.redAccent
                        .withValues(alpha: 0.25 + 0.55 * _pulse.value),
                    width: 6,
                  ),
                ),
              ),
            ),
          ),

        // تدرج للقراءة
        IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.85),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
        ),

        // مؤشر FPS وزمن المعالجة (تشخيص)
        Positioned(
          top: 8,
          left: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              'FPS: $_fps  |  ${_latency}ms',
              style: GoogleFonts.jetBrainsMono(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        Positioned(
          left: 16,
          right: 16,
          bottom: 20,
          child: _buildPanel(),
        ),
      ],
    );
  }

  IconData _dirIcon(String d) {
    if (d == 'يسارك') return Icons.arrow_back;
    if (d == 'يمينك') return Icons.arrow_forward;
    return Icons.arrow_upward;
  }

  Widget _buildPanel() {
    final f = _closest;
    final color = _critical ? AppTheme.danger : AppTheme.accent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
          color: _critical ? AppTheme.danger : AppTheme.border,
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.15),
                ),
                child: Icon(
                  f == null
                      ? Icons.check_circle_outline
                      : (_critical
                      ? Icons.warning_amber_rounded
                      : _dirIcon(f.direction)),
                  color: color,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f == null
                          ? 'حالة المسار'
                          : (_critical ? 'تحذير: عائق قريب!' : 'عائق في المسار'),
                      style: GoogleFonts.cairo(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _status,
                      style: GoogleFonts.cairo(
                        color: AppTheme.foreground,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (f != null)
                Column(
                  children: [
                    Text(
                      f.distanceMeters.toStringAsFixed(1),
                      style: GoogleFonts.jetBrainsMono(
                        color: color,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'متر',
                      style: GoogleFonts.cairo(
                        color: AppTheme.mutedForeground,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (_detections.length > 1) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _detections.skip(1).map((obs) {
                  return Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${obs.label} (${obs.direction})',
                          style: GoogleFonts.cairo(
                              fontSize: 12, color: Colors.white),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${obs.distanceMeters.toStringAsFixed(1)}م',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11,
                            color: AppTheme.accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: AppTheme.primaryFg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.record_voice_over),
              label: Text(
                'نطق الحالة الحالية',
                style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold, fontSize: 15),
              ),
              onPressed: () {
                if (_detections.isEmpty) {
                  VisionService.instance
                      .speak('المسار مفتوح تماماً، لا توجد عوائق مرصودة');
                } else {
                  final parts = _detections.take(4).map((r) {
                    final m = r.distanceMeters.toStringAsFixed(1);
                    return '${r.label} على ${r.direction} على بعد $m متر';
                  }).join('، و ');
                  VisionService.instance.speak(parts);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  final List<DetectionResult> dets;
  _BoxPainter(this.dets);

  @override
  void paint(Canvas canvas, Size size) {
    for (final d in dets) {
      final critical = d.distanceMeters <= 1.5;
      final color = critical
          ? Colors.redAccent
          : (d.distanceMeters <= 3.0 ? Colors.orangeAccent : Colors.greenAccent);

      final r = Rect.fromLTRB(
        d.box.left * size.width,
        d.box.top * size.height,
        d.box.right * size.width,
        d.box.bottom * size.height,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color,
      );

      final tp = TextPainter(
        text: TextSpan(
          text:
          ' ${d.label}  ${d.distanceMeters.toStringAsFixed(1)}م  ${(d.confidence * 100).round()}% ',
          style: TextStyle(
            color: Colors.black,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            backgroundColor: color,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: size.width);

      final dy = (r.top - tp.height).clamp(0.0, size.height - tp.height);
      final dx =
      r.left.clamp(0.0, (size.width - tp.width).clamp(0.0, size.width));
      tp.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(covariant _BoxPainter old) => true;
}