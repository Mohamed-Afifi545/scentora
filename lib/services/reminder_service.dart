import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Zero-bloat local mobile notification scheduler powered by native Android
/// AlarmManager + NotificationChannel (via MethodChannel 'scentora/reminders'),
/// with safe no-op fallback on Web.
class ReminderService {
  static const MethodChannel _channel = MethodChannel('scentora/reminders');

  /// Requests Android 13+ notification permission if needed.
  static Future<bool> ensurePermission() async {
    if (kIsWeb) return true;
    try {
      final res = await _channel.invokeMethod<bool>('requestPermission');
      return res ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Schedules a one-shot reminder after [delay] (e.g. re-apply perfume in 5 hours,
  /// or maceration complete alert in X days).
  static Future<bool> scheduleAfter({
    required int id,
    required Duration delay,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return true;
    try {
      await ensurePermission();
      final triggerAtMillis =
          DateTime.now().add(delay).millisecondsSinceEpoch;
      final res = await _channel.invokeMethod<bool>('scheduleReminder', {
        'id': id,
        'triggerAtMillis': triggerAtMillis,
        'title': title,
        'body': body,
        'repeatDaily': false,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Schedules (or cancels) a daily morning Scent-of-the-Day check-in at [hour]:[minute].
  static Future<bool> setDailyMorningReminder({
    required bool enabled,
    required String title,
    required String body,
    int hour = 9,
    int minute = 0,
  }) async {
    const dailyId = 9001;
    if (kIsWeb) return true;
    try {
      if (!enabled) {
        await _channel.invokeMethod('cancelReminder', {'id': dailyId});
        return true;
      }
      await ensurePermission();
      final now = DateTime.now();
      var next = DateTime(now.year, now.month, now.day, hour, minute);
      if (next.isBefore(now)) next = next.add(const Duration(days: 1));
      final res = await _channel.invokeMethod<bool>('scheduleReminder', {
        'id': dailyId,
        'triggerAtMillis': next.millisecondsSinceEpoch,
        'title': title,
        'body': body,
        'repeatDaily': true,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> cancel(int id) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('cancelReminder', {'id': id});
    } catch (_) {}
  }

  /// Displays an immediate high-priority Android notification (e.g. when a new
  /// GitHub Release update is detected). Safe no-op on Web.
  static Future<bool> showInstantNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return true;
    try {
      await ensurePermission();
      final res = await _channel.invokeMethod<bool>('showInstantNotification', {
        'id': id,
        'title': title,
        'body': body,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Recommended re-apply delay in hours based on longevity (1.0 - 5.0).
  static int suggestedReapplyHours(double longevity) {
    if (longevity >= 4.5) return 8;
    if (longevity >= 3.8) return 6;
    if (longevity >= 2.8) return 4;
    return 3;
  }
}
