import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/core/models/recurring_rule_model.dart';
import 'package:quanlychitieu_app/core/models/reminder_preferences.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/features/reminders/data/reminder_service.dart';
import 'package:quanlychitieu_app/features/reminders/domain/reminder_scheduler_calculator.dart';

class RemindersSettingsScreen extends ConsumerStatefulWidget {
  const RemindersSettingsScreen({super.key});

  @override
  ConsumerState<RemindersSettingsScreen> createState() =>
      _RemindersSettingsScreenState();
}

class _RemindersSettingsScreenState
    extends ConsumerState<RemindersSettingsScreen> {
  bool _permissionDenied = false;

  Future<void> _updatePrefs(ReminderPreferences next) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;

    if (next.anyEnabled && ReminderService.instance.isSupportedPlatform) {
      final granted = await ReminderService.instance.requestPermission();
      if (!granted && mounted) {
        setState(() => _permissionDenied = true);
      } else if (mounted) {
        setState(() => _permissionDenied = false);
      }
    }

    await ref
        .read(authRepositoryProvider)
        .updateReminderPreferences(uid, next);
  }

  Future<void> _pickDailyTime(ReminderPreferences current) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current.dailyHour,
        minute: current.dailyMinute,
      ),
    );
    if (picked != null) {
      await _updatePrefs(
        current.copyWith(dailyHour: picked.hour, dailyMinute: picked.minute),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider).value;
    final prefs = profile?.reminderPreferences ?? const ReminderPreferences();
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final rules = ref.watch(recurringRulesProvider).value ??
        const <RecurringRuleModel>[];
    final wallets = ref.watch(activeWalletsProvider);
    final recentTxs = ref.watch(recentTransactionsProvider).value ?? const [];

    final now = DateTime.now();
    final hasLoggedToday = recentTxs.any(
      (t) =>
          t.transactionDate.year == now.year &&
          t.transactionDate.month == now.month &&
          t.transactionDate.day == now.day,
    );

    final planned = ReminderSchedulerCalculator.computePlans(
      prefs: prefs,
      now: now,
      hasLoggedToday: hasLoggedToday,
      recurringRules: rules,
      wallets: wallets,
      hideBalance: hideBalance,
    );

    final isSupported = ReminderService.instance.isSupportedPlatform;

    return Scaffold(
      appBar: AppBar(title: const Text('Nhắc nhở thông minh')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              if (!isSupported)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    color: colors.warningSurface,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: colors.warning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Thông báo cục bộ hoạt động trên điện thoại Android/iOS. Cấu hình của bạn vẫn được lưu đồng bộ trên Cloud.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              if (_permissionDenied)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    color: colors.expenseSurface,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_off_outlined,
                            color: colors.expense,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Quyền thông báo đang bị tắt. Vui lòng mở Cài đặt hệ thống -> Ứng dụng -> Quyền thông báo để bật lại.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.expense,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 1. Daily reminder
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_outlined),
                      title: const Text('Nhắc ghi chép hằng ngày'),
                      subtitle: const Text(
                        'Tự động bỏ qua nếu trong ngày bạn đã ghi ít nhất 1 giao dịch.',
                      ),
                      value: prefs.dailyEnabled,
                      onChanged: (v) =>
                          _updatePrefs(prefs.copyWith(dailyEnabled: v)),
                    ),
                    if (prefs.dailyEnabled) ...[
                      const Divider(indent: 56),
                      ListTile(
                        leading: const Icon(Icons.schedule_rounded),
                        title: const Text('Khung giờ nhắc mỗi ngày'),
                        trailing: FilledButton.tonal(
                          onPressed: () => _pickDailyTime(prefs),
                          child: Text(prefs.dailyTimeFormatted),
                        ),
                      ),
                      const Divider(indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.event_available_rounded),
                        title: const Text('Bỏ qua nếu hôm nay đã ghi giao dịch'),
                        subtitle: Text(
                          hasLoggedToday && prefs.skipIfLoggedToday
                              ? 'Hôm nay bạn đã có giao dịch nên lịch được dời sang ngày mai.'
                              : 'Tắt mục này nếu muốn luôn nhắc đúng giờ mỗi ngày.',
                        ),
                        value: prefs.skipIfLoggedToday,
                        onChanged: (v) =>
                            _updatePrefs(prefs.copyWith(skipIfLoggedToday: v)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Recurring & Credit reminders
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.repeat_rounded),
                      title: const Text('Cảnh báo hóa đơn định kỳ'),
                      subtitle: const Text(
                        'Nhắc lúc 09:00 sáng trước ngày đến hạn tiền nhà, điện nước...',
                      ),
                      value: prefs.recurringBillsEnabled,
                      onChanged: (v) => _updatePrefs(
                        prefs.copyWith(recurringBillsEnabled: v),
                      ),
                    ),
                    const Divider(indent: 56),
                    SwitchListTile(
                      secondary: const Icon(Icons.credit_card_rounded),
                      title: const Text('Nhắc hạn thanh toán thẻ tín dụng'),
                      subtitle: const Text(
                        'Chỉ nhắc khi thẻ có dư nợ (< 0) và đã cài ngày hạn thanh toán.',
                      ),
                      value: prefs.creditDueEnabled,
                      onChanged: (v) =>
                          _updatePrefs(prefs.copyWith(creditDueEnabled: v)),
                    ),
                    if (prefs.recurringBillsEnabled ||
                        prefs.creditDueEnabled) ...[
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nhắc trước hạn thanh toán: ${prefs.daysBeforeDue} ngày',
                              style: theme.textTheme.titleSmall,
                            ),
                            Slider(
                              value: prefs.daysBeforeDue.toDouble(),
                              min: 1,
                              max: 7,
                              divisions: 6,
                              label: '${prefs.daysBeforeDue} ngày',
                              onChanged: (v) => _updatePrefs(
                                prefs.copyWith(daysBeforeDue: v.round()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Test notification buttons
              if (isSupported)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await ReminderService.instance.showTestNotification(
                            hideBalance: hideBalance,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Đã gửi thông báo thử trên thiết bị!'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Thử ngay'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () async {
                          await ReminderService.instance
                              .scheduleTestIn10Seconds(
                            hideBalance: hideBalance,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Đã hẹn thông báo sau 10 giây! Bạn có thể thu nhỏ app để xem.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.timer_outlined, size: 18),
                        label: const Text('Hẹn thử 10s'),
                      ),
                    ),
                  ],
                ),

              // Upcoming preview
              const SizedBox(height: 20),
              Text(
                'Lịch nhắc sắp tới (${planned.length})',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              if (planned.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Chưa có lịch thông báo nào đang chờ. Bật các công tắc ở trên để kích hoạt.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < planned.length; i++) ...[
                        ListTile(
                          leading: Icon(
                            switch (planned[i].type) {
                              'recurring_bill' => Icons.repeat_rounded,
                              'credit_due' => Icons.credit_card_rounded,
                              _ => Icons.notifications_outlined,
                            },
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(planned[i].title),
                          subtitle: Text(
                            '${planned[i].body}\nDự kiến: ${DateRangeHelper.formatDateTimeShort(planned[i].scheduledAt)}',
                          ),
                          isThreeLine: true,
                        ),
                        if (i < planned.length - 1) const Divider(indent: 56),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
