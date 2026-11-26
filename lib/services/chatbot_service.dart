import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'voice_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;

  ChatMessage({required this.text, required this.isUser})
      : time = DateTime.now();
}

class ChatbotService extends ChangeNotifier {
  // ⚠️ ضع مفتاح Gemini API هنا
  static const String _apiKey = '';
  static const String _model = 'gemini-1.5-flash';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  final List<ChatMessage> _messages = [];
  bool _isThinking = false;
  bool _useAI = true;
  bool _speakReplies = true;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isEmpty => _messages.isEmpty;
  bool get isThinking => _isThinking;
  bool get useAI => _useAI;
  bool get speakReplies => _speakReplies;
  bool get hasApiKey => _apiKey != 'PUT_YOUR_KEY_HERE' && _apiKey.isNotEmpty;

  void setUseAI(bool value) {
    _useAI = value;
    notifyListeners();
  }

  void setSpeakReplies(bool value) {
    _speakReplies = value;
    notifyListeners();
  }

  void clear() {
    _messages.clear();
    notifyListeners();
  }

  Future<String> reply(
      String userMessage, {
        bool isArabic = true,
        bool speakReply = false,
      }) async {
    _messages.add(ChatMessage(text: userMessage, isUser: true));
    _isThinking = true;
    notifyListeners();

    String answer;

    if (_useAI && hasApiKey) {
      answer = await _askGemini(userMessage, isArabic: isArabic);
      if (answer.isEmpty) {
        answer = _localMatch(userMessage.toLowerCase(), isArabic);
      }
    } else {
      answer = _localMatch(userMessage.toLowerCase(), isArabic);
    }

    _messages.add(ChatMessage(text: answer, isUser: false));
    _isThinking = false;
    notifyListeners();

    if (speakReply || _speakReplies) {
      await VoiceService.instance.speak(
        answer,
        interruptOnVoice: true,
      );
    }

    return answer;
  }

  Future<String> _askGemini(String userMessage,
      {required bool isArabic}) async {
    try {
      final systemPrompt = isArabic
          ? '''أنت "نوفا" — مساعد ذكي لتطبيق NovaSight (نظارة ذكية للمكفوفين وضعاف البصر).
الردود لازم تكون:
- قصيرة وواضحة (2-4 جمل)
- مباشرة ومفيدة
- باللغة العربية
- ودودة ومحترمة'''
          : '''You are "Nova" — a smart assistant for NovaSight app (smart glasses for visually impaired).
Responses must be:
- Short and clear (2-4 sentences)
- Direct and helpful
- In English
- Friendly and respectful''';

      final url =
      Uri.parse('$_baseUrl/$_model:generateContent?key=$_apiKey');

      final body = jsonEncode({
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': '$systemPrompt\n\nUser: $userMessage'}
            ],
          }
        ],
        'generationConfig': {
          'temperature': 0.7,
          'maxOutputTokens': 300,
          'topP': 0.9,
        },
      });

      final response = await http
          .post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            return parts[0]['text']?.toString().trim() ?? '';
          }
        }
      }
      return '';
    } catch (_) {
      return '';
    }
  }

  String _localMatch(String input, bool ar) {
    if (_has(input, [
      'glass', 'bluetooth', 'connect', 'pair',
      'نظارة', 'بلوتوث', 'وصل', 'اتصال', 'اقتران'
    ])) {
      return ar
          ? 'لتوصيل النظارة:\n1. شغّل النظارة على وضع الاقتران\n2. افتح تبويب "النظارة"\n3. اضغط "ابحث عن النظارة"\n4. اختار نظارتك'
          : 'To connect:\n1. Turn on pairing mode\n2. Open Glasses tab\n3. Tap Scan\n4. Choose your device';
    }

    if (_has(input, ['sos', 'emergency', 'help', 'طوارئ', 'نجدة', 'مساعدة'])) {
      return ar
          ? 'في الطوارئ:\n• افتح SOS\n• اضغط مع الاستمرار على الزر الأحمر\n• هيرسل موقعك'
          : 'In emergency:\n• Open SOS\n• Hold red button\n• Location is sent';
    }

    if (_has(input, ['family', 'عائلة', 'أهل', 'اخوات', 'ابويا', 'امي'])) {
      return ar
          ? 'صفحة العائلة:\n• موقع كل فرد\n• البطارية\n• حالة الاتصال'
          : 'Family tab:\n• Live location\n• Battery\n• Connection';
    }

    if (_has(input, ['navigate', 'location', 'map', 'route', 'ملاحة', 'موقع', 'خريطة', 'روح', 'اذهب'])) {
      return ar
          ? 'للملاحة:\n1. افتح "الموقع"\n2. اكتب المكان\n3. اضغط "اعرض على الخريطة"'
          : 'To navigate:\n1. Open Location\n2. Type place\n3. Tap Show on Map';
    }

    if (_has(input, ['sense', 'haptic', 'vibrat', 'حاسة', 'اهتزاز', 'ذبذبة'])) {
      return ar
          ? 'الحاسة السادسة:\n• يمين = حاجة يمينك\n• شمال = حاجة شمالك\n• قوي = خطر قريب'
          : 'Sixth Sense:\n• Right = object on right\n• Left = object on left\n• Strong = danger';
    }

    if (_has(input, ['hi', 'hello', 'hey', 'salam', 'مرحب', 'اهلا', 'السلام'])) {
      return ar
          ? 'أهلاً! 👋\nأنا نوفا. اسألني عن:\n• النظارة\n• الملاحة\n• العائلة\n• الطوارئ'
          : 'Hi! 👋\nAsk me about:\n• Glasses\n• Navigation\n• Family\n• Emergency';
    }

    if (_has(input, ['thank', 'شكرا', 'شكرًا', 'تسلم', 'ميرسي'])) {
      return ar ? 'العفو! 🙌' : "You're welcome! 🙌";
    }

    return ar
        ? 'معلش، مش فاهم قصدك. جرّب تسأل عن:\n• "إزاي أوصل النظارة؟"\n• "عايز أروح مكان"\n• "طوارئ"'
        : 'Sorry, didn\'t get that. Try:\n• "How to connect glasses?"\n• "Navigate me"\n• "Emergency"';
  }

  bool _has(String input, List<String> keywords) {
    for (final k in keywords) {
      if (input.contains(k)) return true;
    }
    return false;
  }
}