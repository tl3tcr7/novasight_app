import 'dart:isolate';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:vibration/vibration.dart';

class DetectionResult {
  final String label;
  final double confidence;
  final double distanceMeters;
  final String urgency;
  final String direction;
  final Rect box; // نسبي 0..1 على الصورة بعد التدوير

  DetectionResult({
    required this.label,
    required this.confidence,
    required this.distanceMeters,
    required this.urgency,
    required this.direction,
    this.box = Rect.zero,
  });
}

class _InitMsg {
  final SendPort port;
  final Uint8List modelBytes;
  _InitMsg(this.port, this.modelBytes);
}

class _FrameMsg {
  final TransferableTypedData y, u, v;
  final int w, h, yRow, uvRow, uvPix, rotation;
  _FrameMsg(this.y, this.u, this.v, this.w, this.h, this.yRow, this.uvRow,
      this.uvPix, this.rotation);
}

class VisionService {
  VisionService._();
  static final VisionService instance = VisionService._();

  static const String _modelPath = 'assets/models/best.tflite';
  static const String _labelsPath = 'assets/models/labels.txt';
  static const int _frameSkip = 2;

  // ارتفاع حقيقي تقريبي بالمتر لكل كلاس (لحساب المسافة)
  static const Map<String, double> _realHeight = {
    'Bike': 1.0,
    'Building': 10.0,
    'Car': 1.5,
    'Person': 1.7,
    'Stairs': 1.0,
    'Traffic sign': 0.7,
    'Electrical Pole': 8.0,
    'Road': 1.0,
    'Motorcycle': 1.1,
    'Dustbin': 0.9,
    'Dog': 0.5,
    'Manhole': 0.6,
    'Tree': 4.0,
    'Guard rail': 0.8,
    'Pedestrian crosswalk': 1.0,
    'Truck': 3.0,
    'Bus': 3.2,
    'Bench': 0.9,
    'Traffic Cone': 0.7,
    'Fire hydrant': 0.8,
    'Traffic Barrel': 0.9,
    'Plant Pot': 0.5,
    'Electrical Box': 1.2,
    'Chair': 0.9,
    'Bicycle Rack': 0.8,
  };

  // عدّل الرقم ده بالمعايرة: لو المسافة المعروضة أكبر من الحقيقية قلّله، والعكس
  static const double _focalFactor = 0.85;

  static const Map<String, String> _arabic = {
    'Bike': 'دراجة',
    'Building': 'مبنى',
    'Car': 'سيارة',
    'Person': 'شخص',
    'Stairs': 'سلالم',
    'Traffic sign': 'لافتة مرور',
    'Electrical Pole': 'عمود كهرباء',
    'Road': 'طريق',
    'Motorcycle': 'دراجة نارية',
    'Dustbin': 'سلة قمامة',
    'Dog': 'كلب',
    'Manhole': 'فتحة صرف',
    'Tree': 'شجرة',
    'Guard rail': 'حاجز طريق',
    'Pedestrian crosswalk': 'عبور مشاة',
    'Truck': 'شاحنة',
    'Bus': 'أتوبيس',
    'Bench': 'مقعد',
    'Traffic Cone': 'مخروط مروري',
    'Fire hydrant': 'صنبور إطفاء',
    'Traffic Barrel': 'برميل مروري',
    'Plant Pot': 'أصيص نبات',
    'Electrical Box': 'صندوق كهرباء',
    'Chair': 'كرسي',
    'Bicycle Rack': 'حامل دراجات',
  };

  static const Set<String> _ignored = {
    'Road',
    'Pedestrian crosswalk',
    'Building'
  };

  final FlutterTts _tts = FlutterTts();
  List<String> _labels = [];

  Isolate? _isolate;
  SendPort? _isoPort;

  bool _isModelLoaded = false;
  bool _isProcessing = false;
  int _frameCount = 0;
  Set<String> _prevLabels = {};
  final Map<String, DateTime> _lastSpoken = {};
  DateTime _lastAlertTime =
  DateTime.now().subtract(const Duration(seconds: 10));

  int lastLatencyMs = 0;
  bool get isModelLoaded => _isModelLoaded;

  Future<void> init() async {
    if (_isModelLoaded) return;
    try {
      await _tts.setLanguage("ar");
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS init error: $e');
    }

    try {
      final raw = await rootBundle.loadString(_labelsPath);
      _labels = raw
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final data = await rootBundle.load(_modelPath);
      final bytes =
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

      final ready = ReceivePort();
      _isolate = await Isolate.spawn(
        _isolateMain,
        _InitMsg(ready.sendPort, bytes),
      );
      final first = await ready.first;
      ready.close();
      if (first is SendPort) {
        _isoPort = first;
        _isModelLoaded = true;
        debugPrint('✅ Model ready. labels=${_labels.length}');
      } else {
        debugPrint('❌ Isolate init failed: $first');
      }
    } catch (e, st) {
      debugPrint('❌ Model load error: $e\n$st');
      _isModelLoaded = false;
    }
  }

  /// المسافة بمعادلة الكاميرا الثقبية مدموجة مع هندسة الأفق الأرضي
  double _estimateDistance(String name, double boxH, [double? boxBottom]) {
    final real = _realHeight[name] ?? 1.0;
    if (boxH < 0.02) return 20.0;
    final dFocal = (real * _focalFactor) / boxH;

    if (boxBottom != null && boxBottom > 0.55) {
      final groundRatio = (boxBottom - 0.5).clamp(0.05, 0.5) / 0.5;
      final dGround = (1.5 / groundRatio) * 0.85;
      final merged = (dFocal * 0.75) + (dGround * 0.25);
      return merged.clamp(0.3, 20.0).toDouble();
    }

    return dFocal.clamp(0.3, 20.0).toDouble();
  }

  String _direction(double cx) {
    if (cx < 0.35) return 'يسارك';
    if (cx > 0.65) return 'يمينك';
    return 'أمامك';
  }

  Future<List<DetectionResult>> processCameraImage(
      CameraImage image, {
        int sensorOrientation = 90,
      }) async {
    if (_isProcessing || !_isModelLoaded || _isoPort == null) return [];
    _frameCount++;
    if (_frameCount % _frameSkip != 0) return [];

    _isProcessing = true;
    final sw = Stopwatch()..start();
    try {
      final msg = _FrameMsg(
        TransferableTypedData.fromList([image.planes[0].bytes]),
        TransferableTypedData.fromList([image.planes[1].bytes]),
        TransferableTypedData.fromList([image.planes[2].bytes]),
        image.width,
        image.height,
        image.planes[0].bytesPerRow,
        image.planes[1].bytesPerRow,
        image.planes[1].bytesPerPixel ?? 1,
        sensorOrientation,
      );

      final reply = ReceivePort();
      _isoPort!.send([msg, reply.sendPort]);
      final res = await reply.first.timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );
      reply.close();

      lastLatencyMs = sw.elapsedMilliseconds;
      if (res is! List<double> || res.length < 2) {
        _prevLabels = {};
        return [];
      }
      return _toResults(res);
    } catch (e, st) {
      debugPrint('Error processing frame: $e\n$st');
      return [];
    } finally {
      _isProcessing = false;
    }
  }

  List<DetectionResult> _toResults(List<double> d) {
    final all = <DetectionResult>[];
    for (int i = 1; i + 5 < d.length; i += 6) {
      final box = Rect.fromLTRB(d[i], d[i + 1], d[i + 2], d[i + 3]);
      final score = d[i + 4];
      final cls = d[i + 5].toInt();
      String en = cls < _labels.length ? _labels[cls] : 'class$cls';
      if (_ignored.contains(en)) continue;
      // تجاهل مربعات صغيرة جدًا (غالبًا ضوضاء)
      if (box.width < 0.04 || box.height < 0.04) continue;

      // ── فلاتر التصحيح الهندسي والمنطقي (Spatial & Contextual Sanity Check) ──
      // 1. تصحيح الخلط بين الكلب والكرسي:
      // الكلب الطبيعي كائن منخفض على الأرض (box.top > 0.45). إذا كان الجزء العلوي للكائن يمتد لأعلى (box.top < 0.42)
      // وله نسبة طول إلى عرض رأسية (ظهر الكرسي)، فهذا كرسي (Chair) وليس كلباً!
      if (en == 'Dog') {
        if (box.top < 0.42 || (box.height / box.width > 1.15)) {
          en = 'Chair';
        }
      }

      // 2. تصحيح خطأ السلالم الوهمية من خطوط الأرضيات والسجاد:
      // السلالم الحقيقية تشغل مساحة عريضة في مسار الأقدام السفلي (box.bottom > 0.55 و box.width > 0.25).
      if (en == 'Stairs') {
        if (box.bottom < 0.55 || box.width < 0.22) {
          continue; // تجاهل التنبيه الكاذب للسلالم
        }
      }

      final dist = _estimateDistance(en, box.height, box.bottom);
      all.add(DetectionResult(
        label: _arabic[en] ?? en,
        confidence: score,
        distanceMeters: dist,
        urgency: dist <= 1.5 ? 'critical' : (dist <= 3.0 ? 'warning' : 'info'),
        direction: _direction(box.center.dx),
        box: box,
      ));
    }

    debugPrint('DET raw=${all.length} '
        '${all.map((r) => "${r.label}:${(r.confidence * 100).round()}%@${r.distanceMeters.toStringAsFixed(1)}m").join(" | ")}');

    // ثبات زمني (Temporal Persistence) لمنع الوميض والتنبيهات الخاطئة العابرة
    final confirmed = all.where((r) {
      final seenBefore = _prevLabels.contains(r.label);
      return r.confidence >= 0.55 || (seenBefore && r.confidence >= 0.38);
    }).toList();
    _prevLabels = all.map((r) => r.label).toSet();

    confirmed.sort((a, b) {
      final c = a.distanceMeters.compareTo(b.distanceMeters);
      return c != 0 ? c : b.confidence.compareTo(a.confidence);
    });
    return confirmed;
  }

  Future<void> speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> triggerAlert({
    required String obstacleName,
    required double distanceMeters,
    required String direction,
  }) async {
    await triggerAlertsForAll([
      DetectionResult(
        label: obstacleName,
        confidence: 1.0,
        distanceMeters: distanceMeters,
        urgency: distanceMeters <= 1.5 ? 'critical' : 'warning',
        direction: direction,
      )
    ]);
  }

  /// قراءة ونطق جميع العوائق المرصودة في المشهد دفعة واحدة
  Future<void> triggerAlertsForAll(List<DetectionResult> detections) async {
    if (detections.isEmpty) return;

    final now = DateTime.now();
    final sorted = List<DetectionResult>.from(detections)
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

    final closest = sorted.first;
    final bool isCritical = closest.distanceMeters <= 1.5;

    final int minGapMs = isCritical ? 2500 : 4000;
    if (now.difference(_lastAlertTime).inMilliseconds < minGapMs) return;

    _lastAlertTime = now;

    final hasVibrator = await Vibration.hasVibrator();
    if (isCritical && hasVibrator) {
      Vibration.vibrate(pattern: [0, 400, 100, 400]);
    } else if (closest.distanceMeters <= 3.0 && hasVibrator) {
      Vibration.vibrate(duration: 200);
    }

    final topObstacles = sorted.take(3).toList();
    final parts = <String>[];

    for (final obs in topObstacles) {
      final m = obs.distanceMeters.toStringAsFixed(1);
      final dir = obs.direction;
      if (dir == 'أمامك') {
        parts.add('${obs.label} قدامك على بعد $m متر');
      } else {
        parts.add('${obs.label} على $dir على بعد $m متر');
      }
    }

    final String speechText = isCritical
        ? "خلي بالك! ${parts.join('، و ')}"
        : parts.join('، و ');

    await _tts.speak(speechText);
  }

  void dispose() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _isoPort = null;
    _isModelLoaded = false;
    _prevLabels = {};
    _lastSpoken.clear();
    _tts.stop();
  }
}

// ═══════════════════ كود الـ Isolate ═══════════════════
const double _confThreshold = 0.38;
const double _iouThreshold = 0.45;

void _isolateMain(_InitMsg init) async {
  final cmd = ReceivePort();

  late Interpreter interp;
  try {
    interp = Interpreter.fromBuffer(
      init.modelBytes,
      options: InterpreterOptions()..threads = 4,
    );
  } catch (e) {
    init.port.send('load error: $e');
    return;
  }

  final inShape = interp.getInputTensor(0).shape;
  final outShape = interp.getOutputTensor(0).shape;

  final nchw = inShape.length == 4 && inShape[1] == 3;
  final inH = nchw ? inShape[2] : inShape[1];
  final inW = nchw ? inShape[3] : inShape[2];

  final channelsFirst = outShape[1] < outShape[2];
  final numBoxes = channelsFirst ? outShape[2] : outShape[1];
  final numClasses = (channelsFirst ? outShape[1] : outShape[2]) - 4;

  final outBuf = List.generate(
    outShape[0],
        (_) => List.generate(
      outShape[1],
          (_) => List<double>.filled(outShape[2], 0.0),
    ),
  );

  init.port.send(cmd.sendPort);

  final lbParams = List<double>.filled(4, 0.0);

  await for (final m in cmd) {
    final frame = m[0] as _FrameMsg;
    final SendPort reply = m[1] as SendPort;
    final sw = Stopwatch()..start();
    try {
      final input = _yuvToInput(frame, inH, inW, nchw, lbParams);
      final Object tensor = nchw
          ? input.reshape([1, 3, inH, inW])
          : input.reshape([1, inH, inW, 3]);

      interp.run(tensor, outBuf);

      final dets = _parse(outBuf[0], channelsFirst, numBoxes, numClasses, inW,
          inH, lbParams);
      reply.send(<double>[sw.elapsedMilliseconds.toDouble(), ...dets]);
    } catch (e) {
      reply.send(<double>[]);
    }
  }
}

Float32List _yuvToInput(
    _FrameMsg f, int inH, int inW, bool nchw, List<double> lb) {
  final y = f.y.materialize().asUint8List();
  final u = f.u.materialize().asUint8List();
  final v = f.v.materialize().asUint8List();
  final w = f.w, h = f.h, rot = f.rotation;
  final rotW = (rot == 90 || rot == 270) ? h : w;
  final rotH = (rot == 90 || rot == 270) ? w : h;

  // الحفاظ التام على أبعاد ونسبة العرض للارتفاع (Letterboxing) لمنع تشويه الأشكال
  final double scale = math.min(inW / rotW, inH / rotH);
  final int scaledW = (rotW * scale).round();
  final int scaledH = (rotH * scale).round();
  final int padX = (inW - scaledW) ~/ 2;
  final int padY = (inH - scaledH) ~/ 2;

  lb[0] = padX.toDouble();
  lb[1] = padY.toDouble();
  lb[2] = scaledW.toDouble();
  lb[3] = scaledH.toDouble();

  final plane = inH * inW;
  final out = Float32List(plane * 3);
  int o = 0;
  const double padVal = 114.0 / 255.0; // لون الحشو القياسي لـ YOLO

  for (int oy = 0; oy < inH; oy++) {
    final bool isPadY = oy < padY || oy >= padY + scaledH;
    final double ry = isPadY ? 0.0 : (oy - padY) / scale;

    for (int ox = 0; ox < inW; ox++) {
      final bool isPadX = ox < padX || ox >= padX + scaledW;
      if (isPadY || isPadX) {
        if (nchw) {
          final idx = oy * inW + ox;
          out[idx] = padVal;
          out[plane + idx] = padVal;
          out[2 * plane + idx] = padVal;
        } else {
          out[o++] = padVal;
          out[o++] = padVal;
          out[o++] = padVal;
        }
        continue;
      }

      final double rx = (ox - padX) / scale;
      final int irx = rx.toInt().clamp(0, rotW - 1);
      final int iry = ry.toInt().clamp(0, rotH - 1);

      int sx, sy;
      switch (rot) {
        case 90:
          sx = iry;
          sy = h - 1 - irx;
          break;
        case 180:
          sx = w - 1 - irx;
          sy = h - 1 - iry;
          break;
        case 270:
          sx = w - 1 - iry;
          sy = irx;
          break;
        default:
          sx = irx;
          sy = iry;
      }
      if (sx < 0) sx = 0;
      if (sx > w - 1) sx = w - 1;
      if (sy < 0) sy = 0;
      if (sy > h - 1) sy = h - 1;

      final yp = y[sy * f.yRow + sx];
      final uvI = (sy >> 1) * f.uvRow + (sx >> 1) * f.uvPix;
      final up = u[uvI] - 128;
      final vp = v[uvI] - 128;

      double r = yp + 1.402 * vp;
      double g = yp - 0.344136 * up - 0.714136 * vp;
      double b = yp + 1.772 * up;
      r = r < 0 ? 0 : (r > 255 ? 255 : r);
      g = g < 0 ? 0 : (g > 255 ? 255 : g);
      b = b < 0 ? 0 : (b > 255 ? 255 : b);

      if (nchw) {
        final idx = oy * inW + ox;
        out[idx] = r / 255.0;
        out[plane + idx] = g / 255.0;
        out[2 * plane + idx] = b / 255.0;
      } else {
        out[o++] = r / 255.0;
        out[o++] = g / 255.0;
        out[o++] = b / 255.0;
      }
    }
  }
  return out;
}

double _sigmoid(double x) => 1.0 / (1.0 + math.exp(-x));

List<double> _parse(List<List<double>> out, bool channelsFirst, int n,
    int numC, int inW, int inH, List<double> lb) {
  double coord(int b, int k) => channelsFirst ? out[k][b] : out[b][k];
  double cls(int b, int c) => channelsFirst ? out[4 + c][b] : out[b][4 + c];

  // هل القيم logits؟ وهل الإحداثيات بالبكسل؟
  double minV = double.infinity, maxV = -double.infinity, maxW = 0;
  for (int b = 0; b < n; b += 5) {
    for (int c = 0; c < numC; c++) {
      final s = cls(b, c);
      if (s < minV) minV = s;
      if (s > maxV) maxV = s;
    }
    final w = coord(b, 2);
    if (w > maxW) maxW = w;
  }
  final needSigmoid = minV < -0.01 || maxV > 1.01;
  final pixelCoords = maxW > 2.0;

  final cands = <List<double>>[];
  for (int b = 0; b < n; b++) {
    double best = -double.infinity;
    int bestC = -1;
    for (int c = 0; c < numC; c++) {
      final s = cls(b, c);
      if (s > best) {
        best = s;
        bestC = c;
      }
    }
    if (needSigmoid) best = _sigmoid(best);
    if (best < _confThreshold || bestC < 0) continue;

    double cx = coord(b, 0), cy = coord(b, 1);
    double w = coord(b, 2), h = coord(b, 3);
    if (pixelCoords) {
      cx /= inW;
      cy /= inH;
      w /= inW;
      h /= inH;
    }

    double x1 = cx - w / 2;
    double y1 = cy - h / 2;
    double x2 = cx + w / 2;
    double y2 = cy + h / 2;

    // استعادة الإحداثيات بدقة بعد إزالة الحشو (Un-letterbox)
    if (lb.length >= 4 && lb[2] > 0 && lb[3] > 0) {
      final padX = lb[0] / inW;
      final padY = lb[1] / inH;
      final scaleX = lb[2] / inW;
      final scaleY = lb[3] / inH;

      x1 = (x1 - padX) / scaleX;
      y1 = (y1 - padY) / scaleY;
      x2 = (x2 - padX) / scaleX;
      y2 = (y2 - padY) / scaleY;
    }

    cands.add([
      x1.clamp(0.0, 1.0),
      y1.clamp(0.0, 1.0),
      x2.clamp(0.0, 1.0),
      y2.clamp(0.0, 1.0),
      best,
      bestC.toDouble(),
    ]);
  }

  cands.sort((a, b) => b[4].compareTo(a[4]));
  final keep = <List<double>>[];
  for (final d in cands) {
    bool drop = false;
    for (final k in keep) {
      final same = k[5] == d[5];
      // نفس الكلاس: عتبة عادية. كلاسات مختلفة بتغطي نفس المكان: عتبة أعلى
      if (_iou(k, d) > (same ? _iouThreshold : 0.7)) {
        drop = true;
        break;
      }
    }
    if (!drop) keep.add(d);
    if (keep.length >= 8) break;
  }

  final flat = <double>[];
  for (final k in keep) {
    flat.addAll(k);
  }
  return flat;
}

double _iou(List<double> a, List<double> b) {
  final l = math.max(a[0], b[0]);
  final t = math.max(a[1], b[1]);
  final r = math.min(a[2], b[2]);
  final bt = math.min(a[3], b[3]);
  final iw = r - l, ih = bt - t;
  if (iw <= 0 || ih <= 0) return 0;
  final inter = iw * ih;
  final ua =
      (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - inter;
  return ua <= 0 ? 0 : inter / ua;
}