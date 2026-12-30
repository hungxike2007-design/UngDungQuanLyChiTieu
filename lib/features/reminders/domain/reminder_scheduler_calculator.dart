import 'package:quanlychitieu_app/core/models/recurring_rule_model.dart';
import 'package:quanlychitieu_app/core/models/reminder_preferences.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';

/// Kế hoạch một thông báo cục bộ cần lập lịch trên thiết bị.
class ScheduledReminderPlan {
  const ScheduledReminderPlan({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
    this.repeatsDaily = false,
  });

  final int id;

  /// `daily_log` | `recurring_bill` | `credit_due`
  final String type;
  final String title;
  final String body;
  final DateTime scheduledAt;

  /// Payload điều hướng: `quick_add` | `recurring` | `wallets`
  final String payload;
  final bool repeatsDaily;
}

/// Bộ tính lịch nhắc nhở thuần Dart (100% unit-testable) tuân thủ đầy đủ spec `001-smart-reminders`:
/// - Tự bỏ qua nhắc ghi chép hôm nay nếu đã có giao dịch trong ngày.
/// - Tự ẩn số tiền khi Privacy Mode đang bật.
/// - Chỉ nhắc thẻ tín dụng đang hoạt động và có dư nợ (`currentBalance < 0`).
abstract final class ReminderSchedulerCalculator {
  static const int dailyReminderId = 1001;

  static List<ScheduledReminderPlan> computePlans({
    required ReminderPreferences prefs,
    required DateTime now,
    required bool hasLoggedToday,
    required List<RecurringRuleModel> recurringRules,
    required List<WalletModel> wallets,
    required bool hideBalance,
  }) {
    final plans = <ScheduledReminderPlan>[];

    // 1. Nhắc ghi chép hằng ngày (mặc định 21:00)
    if (prefs.dailyEnabled) {
      var target = DateTime(
        now.year,
        now.month,
        now.day,
        prefs.dailyHour,
        prefs.dailyMinute,
      );
      final shouldSkipToday = prefs.skipIfLoggedToday && hasLoggedToday;
      if (shouldSkipToday || !target.isAfter(now)) {
        target = target.add(const Duration(days: 1));
      }
      plans.add(
        ScheduledReminderPlan(
          id: dailyReminderId,
          type: 'daily_log',
          title: 'Đừng quên ghi chi tiêu hôm nay',
          body: 'Chỉ mất 5 giây để cập nhật sổ thu chi trong ngày của bạn.',
          scheduledAt: target,
          payload: 'quick_add',
          repeatsDaily: false,
        ),
      );
    }

    // 2. Nhắc hóa đơn định kỳ sắp đến hạn (trước N ngày vào billReminderHour:00)
    if (prefs.recurringBillsEnabled) {
      for (final rule in recurringRules) {
        if (!rule.isActive) continue;
        final dueDate = DateTime(
          rule.nextRunDate.year,
          rule.nextRunDate.month,
          rule.nextRunDate.day,
        );
        final notifyDay = dueDate.subtract(Duration(days: prefs.daysBeforeDue));
        final scheduled = DateTime(
          notifyDay.year,
          notifyDay.month,
          notifyDay.day,
          prefs.billReminderHour,
        );
        if (!scheduled.isAfter(now)) continue;

        final name = rule.note.trim().isNotEmpty
            ? rule.note.trim()
            : 'Khoản định kỳ';
        final dateStr =
            '${dueDate.day.toString().padLeft(2, '0')}/${dueDate.month.toString().padLeft(2, '0')}';
        final body = hideBalance
            ? '$name sắp đến hạn vào ngày $dateStr (còn ${prefs.daysBeforeDue} ngày).'
            : '$name (${CurrencyFormatter.formatVnd(rule.amount)}) sắp đến hạn ngày $dateStr.';

        plans.add(
          ScheduledReminderPlan(
            id: 3000 + (_stableHash(rule.id) % 50000),
            type: 'recurring_bill',
            title: 'Hóa đơn định kỳ sắp đến hạn',
            body: body,
            scheduledAt: scheduled,
            payload: 'recurring',
          ),
        );
      }
    }

    // 3. Nhắc thanh toán thẻ tín dụng (chỉ khi thẻ chưa lưu trữ và còn dư nợ < 0)
    if (prefs.creditDueEnabled) {
      for (final wallet in wallets) {
        if (wallet.isArchived ||
            wallet.type != 'credit' ||
            wallet.currentBalance >= 0 ||
            wallet.dueDay == null) {
          continue;
        }
        final dueDay = wallet.dueDay!.clamp(1, 28);
        final dueDate = _nextMonthlyDate(now, dueDay);
        final notifyDay = dueDate.subtract(Duration(days: prefs.daysBeforeDue));
        var scheduled = DateTime(
          notifyDay.year,
          notifyDay.month,
          notifyDay.day,
          prefs.billReminderHour,
        );
        if (!scheduled.isAfter(now)) {
          final nextMonthDue = DateTime(dueDate.year, dueDate.month + 1, dueDay);
          final nextNotify =
              nextMonthDue.subtract(Duration(days: prefs.daysBeforeDue));
          scheduled = DateTime(
            nextNotify.year,
            nextNotify.month,
            nextNotify.day,
            prefs.billReminderHour,
          );
        }

        final debt = wallet.currentBalance.abs();
        final body = hideBalance
            ? 'Thẻ "${wallet.name}" sắp đến hạn thanh toán (ngày $dueDay hằng tháng).'
            : 'Thẻ "${wallet.name}" còn dư nợ ${CurrencyFormatter.formatVnd(debt)} — hạn thanh toán ngày $dueDay.';

        plans.add(
          ScheduledReminderPlan(
            id: 60000 + (_stableHash(wallet.id) % 30000),
            type: 'credit_due',
            title: 'Nhắc thanh toán thẻ tín dụng',
            body: body,
            scheduledAt: scheduled,
            payload: 'wallets',
          ),
        );
      }
    }

    plans.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return plans;
  }

  static DateTime _nextMonthlyDate(DateTime now, int day) {
    final thisMonth = DateTime(now.year, now.month, day);
    final today = DateTime(now.year, now.month, now.day);
    if (!thisMonth.isBefore(today)) return thisMonth;
    return DateTime(now.year, now.month + 1, day);
  }

  static int _stableHash(String input) {
    var hash = 0;
    for (final code in input.codeUnits) {
      hash = ((hash * 31) + code) & 0x7fffffff;
    }
    return hash;
  }
}
