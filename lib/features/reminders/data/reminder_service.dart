import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:quanlychitieu_app/features/reminders/domain/reminder_scheduler_calculator.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Dịch vụ quản lý thông báo cục bộ trên Android/iOS (an toàn no-op trên Web/Desktop).
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  ValueChanged<String>? _onTapPayload;
  String? _pendingLaunchPayload;

  bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  String? consumePendingPayload() {
    final p = _pendingLaunchPayload;
    _pendingLaunchPayload = null;
    return p;
  }

  void setOnTapHandler(ValueChanged<String> handler) {
    _onTapPayload = handler;
    final pending = consumePendingPayload();
    if (pending != null) {
      handler(pending);
    }
  }

  Future<void> init() async {
    if (_initialized || !isSupportedPlatform) return;

    tz.initializeTimeZones();
    try {
      // Múi giờ mặc định Việt Nam (UTC+7); nếu offset máy khác, timezone local vẫn khớp TZDateTime.from
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    } catch (_) {
      // Giữ location mặc định nếu không tìm thấy
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          if (_onTapPayload != null) {
            _onTapPayload!(payload);
          } else {
            _pendingLaunchPayload = payload;
          }
        }
      },
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      final payload = launchDetails?.notificationResponse?.payload;
      if (payload != null && payload.isNotEmpty) {
        _pendingLaunchPayload = payload;
      }
    }

    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (!isSupportedPlatform) return false;
    await init();

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return false;
  }

  NotificationDetails _detailsFor(String type) {
    final (channelId, channelName) = switch (type) {
      'recurring_bill' => ('recurring_bills', 'Hóa đơn định kỳ'),
      'credit_due' => ('credit_due', 'Thanh toán thẻ tín dụng'),
      _ => ('daily_reminders', 'Nhắc ghi chép hằng ngày'),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  Future<void> syncSchedules(List<ScheduledReminderPlan> plans) async {
    if (!isSupportedPlatform) return;
    await init();

    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (req.id == ReminderSchedulerCalculator.dailyReminderId ||
          req.id >= 3000) {
        await _plugin.cancel(id: req.id);
      }
    }

    for (final plan in plans) {
      final scheduledTz = tz.TZDateTime.from(plan.scheduledAt, tz.local);
      if (!scheduledTz.isAfter(tz.TZDateTime.now(tz.local))) continue;

      await _plugin.zonedSchedule(
        id: plan.id,
        title: plan.title,
        body: plan.body,
        scheduledDate: scheduledTz,
        notificationDetails: _detailsFor(plan.type),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: plan.payload,
      );
    }
  }

  Future<void> showTestNotification({required bool hideBalance}) async {
    if (!isSupportedPlatform) return;
    await init();
    final granted = await requestPermission();
    if (!granted) return;

    await _plugin.show(
      id: 9999,
      title: 'Nhắc nhở thông minh đang hoạt động',
      body: hideBalance
          ? 'Chế độ ẩn số dư đang bật — số tiền sẽ luôn được che trên thông báo.'
          : 'Bạn sẽ nhận nhắc ghi chép & cảnh báo hóa đơn đúng giờ.',
      notificationDetails: _detailsFor('daily_log'),
      payload: 'quick_add',
    );
  }

  Future<void> cancelAll() async {
    if (!isSupportedPlatform || !_initialized) return;
    await _plugin.cancelAll();
  }
}
