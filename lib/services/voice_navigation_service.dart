import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'voice_service.dart';
import '../screens/live_detection_screen.dart';
import '../screens/ocr_reader_screen.dart';
import '../screens/sos_screen.dart';
import '../screens/chatbot_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/haptic_screen.dart';

class VoiceNavigationService {
  VoiceNavigationService._();
  static final VoiceNavigationService instance = VoiceNavigationService._();

  Future<bool> handleVoiceCommand({
    required BuildContext context,
    required String rawCommand,
    required bool isArabic,
    Function(int tabIndex)? onSwitchTab,
  }) async {
    final text = rawCommand.toLowerCase().trim();
    if (text.isEmpty) return false;

    // 1. كاميرا و مسار
    if (_matches(text, ['كاميرا', 'مسار', 'طريق', 'عوائق', 'شوف', 'قدامي', 'رصد', 'safepath', 'camera'])) {
      await VoiceService.instance.speak(isArabic ? 'حاضر، جارٍ فتح كاميرا رصد المسار' : 'Opening SafePath');
      if (!context.mounted) return true;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveDetectionScreen()));
      return true;
    }

    // 2. قراءة
    if (_matches(text, ['اقرا', 'اقرأ', 'قراءة', 'نص', 'ورقة', 'كتاب', 'يافطة', 'لوحة', 'read', 'ocr'])) {
      await VoiceService.instance.speak(isArabic ? 'حاضر، جارٍ فتح قارئ النصوص' : 'Opening text reader');
      if (!context.mounted) return true;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const OcrReaderScreen()));
      return true;
    }

    // 3. خريطة
    if (_matches(text, ['خريطة', 'موقع', 'مكان', 'موقعي', 'انا فين', 'أنا فين', 'ملاحة', 'روح', 'وديني', 'map', 'location'])) {
      await VoiceService.instance.speak(isArabic ? 'جارٍ الانتقال لشاشة الخريطة' : 'Opening map');
      onSwitchTab?.call(1);
      return true;
    }

    // 4. طوارئ
    if (_matches(text, ['طوارئ', 'طوارئء', 'ساعدني', 'نجدة', 'استغاثة', 'خطر', 'sos', 'help', 'emergency'])) {
      final hasVib = await Vibration.hasVibrator();
      if (hasVib) {
        Vibration.vibrate(pattern: [0, 800, 200, 800]);
      }
      await VoiceService.instance.speak(isArabic ? 'تم تفعيل نداء الطوارئ' : 'Triggering SOS');
      if (!context.mounted) return true;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SosScreen()));
      return true;
    }

    // 5. نظارة
    if (_matches(text, ['نظارة', 'بلوتوث', 'ربط', 'توصيل', 'اتصال', 'بطارية', 'شحن', 'glasses', 'bluetooth'])) {
      await VoiceService.instance.speak(isArabic ? 'جارٍ فتح شاشة النظارة' : 'Opening glasses');
      onSwitchTab?.call(3);
      return true;
    }

    // 6. عائلة
    if (_matches(text, ['عائلة', 'عيلتي', 'اهلي', 'أهلي', 'مشاركة', 'اتصال بالعائلة', 'family'])) {
      await VoiceService.instance.speak(isArabic ? 'جارٍ فتح شاشة العائلة' : 'Opening family');
      onSwitchTab?.call(2);
      return true;
    }

    // 7. اهتزاز
    if (_matches(text, ['اهتزاز', 'حساسات', 'فايبريشن', 'haptic', 'sense'])) {
      await VoiceService.instance.speak(isArabic ? 'جارٍ فتح شاشة الاهتزاز' : 'Opening haptics');
      if (!context.mounted) return true;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const HapticScreen()));
      return true;
    }

    // 8. إعدادات
    if (_matches(text, ['اعدادات', 'إعدادات', 'ضبط', 'settings'])) {
      await VoiceService.instance.speak(isArabic ? 'جارٍ فتح الإعدادات' : 'Opening settings');
      if (!context.mounted) return true;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
      return true;
    }

    // 9. شات بوت
    if (_matches(text, ['مساعد', 'شات', 'ذكاء', 'نوفا', 'chatbot', 'assistant'])) {
      await VoiceService.instance.speak(isArabic ? 'أهلاً بك، أنا نوفا' : 'Hello, I am Nova');
      if (!context.mounted) return true;
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatbotScreen()));
      return true;
    }

    await VoiceService.instance.speak(
      isArabic ? 'سمعتك تقول: $rawCommand. جرب تقول: كاميرا، اقرأ، خريطة، أو طوارئ.' : 'You said: $rawCommand. Try: camera, read, map, or sos.',
    );
    return false;
  }

  bool _matches(String text, List<String> keywords) {
    for (final kw in keywords) {
      if (text.contains(kw)) return true;
    }
    return false;
  }
}