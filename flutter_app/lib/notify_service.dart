import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Native Android & iOS local notification bridge.
class NotifyService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(const InitializationSettings(android: android, iOS: darwin));
      _ready = true;
    } catch (e) {
      debugPrint('NotifyService init skipped: $e');
    }
  }

  /// Requests OS notification permission on Android 13+ / iOS.
  static Future<bool> requestPermission() async {
    await init();
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      final a = await androidImpl?.requestNotificationsPermission();
      final i = await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);
      return (a ?? true) && (i ?? true);
    } catch (e) {
      debugPrint('NotifyService permission error: $e');
      return false;
    }
  }

  static Future<void> show({required String title, required String body}) async {
    await init();
    if (!_ready) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'taskora_reminders',
          'Taskora Reminders',
          channelDescription: 'Task deadlines and scheduled reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);
      await _plugin.show(id, title, body, details);
    } catch (e) {
      debugPrint('NotifyService show skipped: $e');
    }
  }
}
