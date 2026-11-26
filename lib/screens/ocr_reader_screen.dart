import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class OcrReaderScreen extends StatefulWidget {
  const OcrReaderScreen({super.key});

  @override
  State<OcrReaderScreen> createState() => _OcrReaderScreenState();
}

class _OcrReaderScreenState extends State<OcrReaderScreen> {
  CameraController? _cameraController;
  final FlutterTts _tts = FlutterTts();

  bool _isCameraReady = false;
  bool _isProcessing = false;
  bool _isTorchOn = false;
  String _recognizedText = "وجّه الكاميرا نحو النص ثم اضغط زر الالتقاط...";
  String _detectedLanguage = "عربي / English";

  @override
  void initState() {
    super.initState();
    _initTts();
    _initCamera();
  }

  Future<void> _initTts() async {
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      // دقة VeryHigh لضمان وضوح أدق التفاصيل والحروف الصغيرة
      final controller = CameraController(
        backCamera,
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      _cameraController = controller;

      await controller.initialize();
      try {
        await controller.setFocusMode(FocusMode.auto);
        await controller.setExposureMode(ExposureMode.auto);
      } catch (_) {}

      if (!mounted) return;

      setState(() => _isCameraReady = true);
    } catch (e) {
      debugPrint("Camera OCR init error: $e");
    }
  }

  Future<void> _toggleTorch() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    try {
      _isTorchOn = !_isTorchOn;
      await ctrl.setFlashMode(_isTorchOn ? FlashMode.torch : FlashMode.off);
      setState(() {});
    } catch (e) {
      debugPrint('Torch error: $e');
    }
  }

  Future<void> _speak(String text, bool arabic) async {
    await _tts.stop();
    await _tts.setLanguage(arabic ? "ar" : "en-US");
    await _tts.speak(text);
  }

  /// محرك Google ML Kit فائق الدقة (للأرقام والنصوص اللاتينية والإنجليزية)
  Future<String> _extractWithMlKit(String path) async {
    try {
      final inputImage = InputImage.fromFilePath(path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognized = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();
      return recognized.text;
    } catch (e) {
      debugPrint("ML Kit OCR error: $e");
      return "";
    }
  }

  /// محرك Tesseract OCR العصبي (LSTM) للنصوص والكلمات العربية
  Future<String> _extractWithTesseract(String path) async {
    try {
      final String extracted = await FlutterTesseractOcr.extractText(
        path,
        language: 'ara+eng',
        args: {
          "psm": "3", // Fully automatic page segmentation
          "oem": "1", // Neural nets LSTM engine only
          "preserve_interword_spaces": "1",
        },
      );
      return extracted;
    } catch (e) {
      debugPrint("Tesseract OCR error: $e");
      return "";
    }
  }

  /// تنقية النصوص المستخرجة وحذف الرموز والضوضاء العشوائية
  String _cleanOcrText(String raw) {
    if (raw.trim().isEmpty) return "";
    return raw
        .replaceAll(RegExp(r'[\r\t]'), ' ')
        .replaceAll(RegExp(r' {2,}'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .split('\n')
        .map((line) => line.trim())
        .where((line) {
          if (line.isEmpty) return false;
          // تصفية الأسطر التي تحتوي فقط على رموز تشويش
          return line.length > 1 || RegExp(r'[a-zA-Z0-9\u0600-\u06FF]').hasMatch(line);
        })
        .join('\n')
        .trim();
  }

  Future<void> _captureAndReadText() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || _isProcessing) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _recognizedText = "جارٍ مسح وتحليل النص بأعلى دقة...";
    });

    try {
      // تثبيت الفوكس قبل الالتقاط
      try {
        await controller.setFocusMode(FocusMode.auto);
        await Future.delayed(const Duration(milliseconds: 150));
      } catch (_) {}

      final xFile = await controller.takePicture();

      // تشغيل المحركين بالتوازي لسرعة استجابة فائقة وأعلى دقة ممكنة
      final results = await Future.wait([
        _extractWithMlKit(xFile.path),
        _extractWithTesseract(xFile.path),
      ]);

      final mlRaw = results[0];
      final tessRaw = results[1];

      final mlClean = _cleanOcrText(mlRaw);
      final tessClean = _cleanOcrText(tessRaw);

      final hasArabicInTess = RegExp(r'[\u0600-\u06FF]').hasMatch(tessClean);
      final hasArabicInMl = RegExp(r'[\u0600-\u06FF]').hasMatch(mlClean);

      String finalText = "";
      String langLabel = "English (EN)";

      if (hasArabicInTess || hasArabicInMl) {
        langLabel = "عربي (AR)";
        // إذا وجد نص عربي، اعتمد على Tesseract للنص العربي مع دمج أي نصوص إنجليزية/أرقام دقيقة من ML Kit
        if (tessClean.isNotEmpty) {
          finalText = tessClean;
          if (mlClean.isNotEmpty && !finalText.contains(mlClean) && mlClean.length > 2) {
            finalText = "$finalText\n$mlClean";
          }
        } else {
          finalText = mlClean;
        }
      } else if (mlClean.isNotEmpty) {
        // نص إنجليزي أو أرقام فقط: ML Kit تعطي دقة 99%+ وتتفوق تماماً
        finalText = mlClean;
        langLabel = "English / Numbers";
      } else {
        finalText = tessClean;
      }

      finalText = _cleanOcrText(finalText);
      final bool hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(finalText);

      if (!mounted) return;

      setState(() {
        _recognizedText =
            finalText.isEmpty ? "لم يتم العثور على نصوص واضحة في الصورة." : finalText;
        _detectedLanguage = langLabel;
      });

      if (finalText.isNotEmpty) {
        await _speak(
          hasArabic ? "النص المقروء هو: $finalText" : "The text says: $finalText",
          hasArabic,
        );
      } else {
        await _speak("لم يتم رصد أي نص في الصورة. حاول التقريب أو تشغيل الإضاءة.", true);
      }
    } catch (e, st) {
      debugPrint('OCR ERROR: $e\n$st');
      if (mounted) {
        setState(() {
          _recognizedText = "حدث خطأ أثناء معالجة الصورة: $e";
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        centerTitle: true,
        title: Text(
          'قارئ النصوص الذكي',
          style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_isCameraReady)
            IconButton(
              icon: Icon(
                _isTorchOn ? Icons.flash_on : Icons.flash_off,
                color: _isTorchOn ? AppTheme.accent : Colors.white70,
              ),
              tooltip: 'تشغيل/إطفاء الكشاف',
              onPressed: _toggleTorch,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: _isCameraReady && _cameraController != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: _cameraController!.value.previewSize!.height,
                            height: _cameraController!.value.previewSize!.width,
                            child: CameraPreview(_cameraController!),
                          ),
                        ),
                        if (_isProcessing)
                          Container(
                            color: Colors.black54,
                            child: const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(color: AppTheme.primary),
                                  SizedBox(height: 12),
                                  Text(
                                    "جارٍ قراءة النص بأعلى دقة...",
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    )
                  : const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _detectedLanguage,
                        style: GoogleFonts.cairo(
                          color: AppTheme.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_recognizedText.isNotEmpty &&
                          !_recognizedText.startsWith("وجّه") &&
                          !_recognizedText.startsWith("لم يتم") &&
                          !_recognizedText.startsWith("جارٍ"))
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.volume_up, color: AppTheme.primary, size: 20),
                              tooltip: 'إعادة القراءة صوتياً',
                              onPressed: () {
                                final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(_recognizedText);
                                _speak(_recognizedText, hasArabic);
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
                              tooltip: 'نسخ النص',
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: _recognizedText));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("تم نسخ النص للحافظة"),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 4),
                  Expanded(
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _recognizedText,
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 17,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      minimumSize: const Size.fromHeight(56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt, color: Colors.black),
                    onPressed: _isProcessing ? null : _captureAndReadText,
                    label: Text(
                      _isProcessing ? 'جاري القراءة...' : 'التقاط وقراءة النص',
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
