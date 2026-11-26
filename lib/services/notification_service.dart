import 'package:flutter/foundation.dart';
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  Future<void> init() async {
    debugPrint('Notifications service initialized');
  }
}