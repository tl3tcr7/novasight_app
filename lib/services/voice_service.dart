import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _initialized = false;
  bool _sttAvailable = false;
  bool _permissionsRequested = false;
  String _currentLang = 'ar-SA';
  bool _isSpeaking = false;

  bool get isSpeaking => _isSpeaking;

  Future<void> init({String? localeId}) async {
    if (localeId != null) _currentLang = localeId;
    if (_initialized) return;

    try {
      if (!_permissionsRequested) {
        _permissionsRequested = true;
        await _requestPermissions();
      }

      await _tts.setLanguage(_currentLang);
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      _tts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _tts.setCancelHandler(() {
        _isSpeaking = false;
      });

      _tts.setErrorHandler((msg) {
        _isSpeaking = false;
      });

      _sttAvailable = await _stt.initialize(
        onError: (error) {},
        onStatus: (status) {},
      );
    } catch (_) {}

    _initialized = true;
  }

  Future<void> _requestPermissions() async {
    try {
      final micStatus = await Permission.microphone.status;
      if (micStatus.isDenied) {
        await Permission.microphone.request();
      }
      final speechStatus = await Permission.speech.status;
      if (speechStatus.isDenied) {
        await Permission.speech.request();
      }
    } catch (_) {}
  }

  Future<void> setLanguage({required bool isArabic}) async {
    _currentLang = isArabic ? 'ar-SA' : 'en-US';
    try {
      await _tts.setLanguage(_currentLang);
    } catch (_) {}
  }

  Future<void> speak(String text, {bool interruptOnVoice = false}) async {
    await init();
    try {
      if (_isSpeaking) {
        await _tts.stop();
      }

      _isSpeaking = true;

      await _tts.speak(text);

      if (interruptOnVoice && _sttAvailable) {
        _startVoiceInterruption();
      }
    } catch (_) {
      _isSpeaking = false;
    }
  }

  void _startVoiceInterruption() {
    try {
      _stt.listen(
        onResult: (result) {
          if (result.recognizedWords.isNotEmpty && _isSpeaking) {
            _tts.stop();
            _stt.stop();
            _isSpeaking = false;
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: _currentLang,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 1),
        ),
      );
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
      await _stt.stop();
      _isSpeaking = false;
    } catch (_) {}
  }

  Future<String?> listenOnce({
    required bool isArabic,
    Duration? listenFor,
  }) async {
    await init();
    if (!_sttAvailable) {
      await _requestPermissions();
      _sttAvailable = await _stt.initialize();
      if (!_sttAvailable) return null;
    }

    String? result;
    try {
      await _stt.listen(
        onResult: (r) {
          if (r.finalResult) result = r.recognizedWords;
        },
        listenOptions: SpeechListenOptions(
          localeId: isArabic ? 'ar-SA' : 'en-US',
          listenFor: listenFor ?? const Duration(seconds: 7),
          pauseFor: const Duration(seconds: 2),
        ),
      );
      await Future.delayed(
          Duration(seconds: (listenFor?.inSeconds ?? 7) + 1));
    } catch (_) {}
    return result;
  }

  Future<String?> listenUntilSilence({required bool isArabic}) async {
    await init();
    if (!_sttAvailable) return null;

    String? result = '';
    final completer = Completer<String?>();

    try {
      await _stt.listen(
        onResult: (r) {
          if (r.recognizedWords.isNotEmpty) {
            result = r.recognizedWords;
          }
          if (r.finalResult) {
            if (!completer.isCompleted) {
              completer.complete(result);
            }
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: isArabic ? 'ar-SA' : 'en-US',
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 2),
        ),
      );

      return await completer.future
          .timeout(const Duration(seconds: 15), onTimeout: () => result);
    } catch (_) {
      return result;
    }
  }

  void dispose() {
    _tts.stop();
    _stt.stop();
  }
}