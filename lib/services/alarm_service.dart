import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralises all alarm/sound/notification logic.
class AlarmService {
  AlarmService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _prefKey = 'alarm_enabled';

  // ── Initialise (call once from main()) ───────────────────────
  static Future<void> init() async {
    if (_ready) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: darwin, macOS: darwin),
    );

    // Create a max-importance channel so notifications appear as
    // heads-up banners (with sound) even when the app is in foreground.
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'iot_alarm',
            'Alarme IoT Monitor',
            description: 'Alertas sonoros dos sensores',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            enableLights: true,
            ledColor: Color(0xFFEF4444),
          ),
        );

    _ready = true;
  }

  // ── Preference ────────────────────────────────────────────────
  static Future<bool> isEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_prefKey) ?? true;
  }

  static Future<void> setEnabled(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_prefKey, v);
  }

  // ── Trigger ───────────────────────────────────────────────────
  /// Plays system sound + haptic + shows a heads-up notification.
  static Future<void> trigger({
    required String title,
    required String body,
    bool isCritical = false,
  }) async {
    if (!await isEnabled()) return;
    if (!_ready) await init();

    // Immediate in-app feedback
    unawaited(SystemSound.play(SystemSoundType.alert));
    unawaited(HapticFeedback.vibrate());

    final ledColor = isCritical ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);

    final android = AndroidNotificationDetails(
      'iot_alarm',
      'Alarme IoT Monitor',
      channelDescription: 'Alertas sonoros dos sensores',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      color: ledColor,
      ledColor: ledColor,
      ledOnMs: 300,
      ledOffMs: 300,
      fullScreenIntent: isCritical,        // lock-screen pop-up on critical
      visibility: NotificationVisibility.public,
      category: isCritical
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      ticker: title,
    );

    const darwin = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.critical,
    );

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000,
      title,
      body,
      NotificationDetails(android: android, iOS: darwin, macOS: darwin),
    );
  }

  /// Cancel all pending alarm notifications.
  static Future<void> cancelAll() => _plugin.cancelAll();
}

// Helper to avoid lint warning for unawaited futures
void unawaited(Future<void> f) {}
