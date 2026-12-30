import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Dịch vụ thông báo cục bộ: nhắc ghi chép hằng ngày & cảnh báo vượt ngân sách.
abstract final class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const int _dailyReminderId = 1001;
  static const int _budgetAlertBaseId = 2000;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (_) {
      // Bỏ qua trong môi trường test hoặc nền tảng không hỗ trợ
    }
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    if (!_initialized) return false;
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      return (await androidImpl.requestNotificationsPermission()) ?? false;
    }
    final iosImpl = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosImpl != null) {
      return (await iosImpl.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          )) ??
          false;
    }
    return true;
  }

  static Future<void> scheduleDailyReminder({
    int hour = 20,
    int minute = 0,
  }) async {
    if (kIsWeb) return;
    await init();
    if (!_initialized) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_reminder_channel',
        'Nhắc ghi chép hằng ngày',
        channelDescription: 'Nhắc nhở ghi chép thu chi cuối ngày',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: 'Nhắc nhở ghi chép chi tiêu',
      body: 'Đã 20:00 rồi! Đừng quên ghi lại các khoản thu chi hôm nay nhé.',
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancelDailyReminder() async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(id: _dailyReminderId);
  }

  static Future<void> showBudgetAlert({
    required String budgetId,
    required String label,
    required int percent,
    required bool isExceeded,
  }) async {
    if (kIsWeb) return;
    await init();
    if (!_initialized) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'budget_alert_channel',
        'Cảnh báo ngân sách',
        channelDescription: 'Thông báo khi chi tiêu chạm ngưỡng hoặc vượt hạn mức',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final title = isExceeded
        ? 'Vượt hạn mức ngân sách!'
        : 'Sắp vượt ngân sách ($percent%)';
    final body = isExceeded
        ? 'Chi tiêu "$label" đã đạt $percent% hạn mức đặt ra.'
        : 'Chi tiêu "$label" đã chạm ngưỡng cảnh báo ($percent%).';

    await _plugin.show(
      id: _budgetAlertBaseId + (budgetId.hashCode.abs() % 500),
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
