import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/core/models/recurring_rule_model.dart';
import 'package:quanlychitieu_app/core/models/reminder_preferences.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/features/reminders/domain/reminder_scheduler_calculator.dart';

void main() {
  group('ReminderSchedulerCalculator (#6 Smart Reminders)', () {
    test('schedules daily reminder for today when user has NOT logged today', () {
      final now = DateTime(2026, 12, 30, 14, 0);
      final plans = ReminderSchedulerCalculator.computePlans(
        prefs: const ReminderPreferences(dailyEnabled: true, dailyHour: 21),
        now: now,
        hasLoggedToday: false,
        recurringRules: const [],
        wallets: const [],
        hideBalance: false,
      );

      expect(plans, hasLength(1));
      expect(plans.first.scheduledAt, DateTime(2026, 12, 30, 21, 0));
      expect(plans.first.payload, 'quick_add');
    });

    test('skips today and schedules for tomorrow when user already logged today', () {
      final now = DateTime(2026, 12, 30, 14, 0);
      final plans = ReminderSchedulerCalculator.computePlans(
        prefs: const ReminderPreferences(dailyEnabled: true, dailyHour: 21),
        now: now,
        hasLoggedToday: true,
        recurringRules: const [],
        wallets: const [],
        hideBalance: false,
      );

      expect(plans, hasLength(1));
      expect(plans.first.scheduledAt, DateTime(2026, 12, 31, 21, 0));
    });

    test('still schedules for today when skipIfLoggedToday is false', () {
      final now = DateTime(2026, 12, 30, 14, 0);
      final plans = ReminderSchedulerCalculator.computePlans(
        prefs: const ReminderPreferences(
          dailyEnabled: true,
          dailyHour: 21,
          skipIfLoggedToday: false,
        ),
        now: now,
        hasLoggedToday: true,
        recurringRules: const [],
        wallets: const [],
        hideBalance: false,
      );

      expect(plans, hasLength(1));
      expect(plans.first.scheduledAt, DateTime(2026, 12, 30, 21, 0));
    });

    test('schedules recurring bill reminder N days before due date and respects Privacy Mode', () {
      final now = DateTime(2026, 12, 30, 10, 0);
      final rule = RecurringRuleModel(
        id: 'rule_rent',
        walletId: 'wallet_bank',
        categoryId: 'exp_housing',
        type: 'expense',
        amount: 4500000,
        note: 'Tiền thuê nhà',
        frequency: 'monthly',
        nextRunDate: DateTime(2027, 1, 5),
      );

      final visiblePlans = ReminderSchedulerCalculator.computePlans(
        prefs: const ReminderPreferences(
          recurringBillsEnabled: true,
          daysBeforeDue: 2,
        ),
        now: now,
        hasLoggedToday: false,
        recurringRules: [rule],
        wallets: const [],
        hideBalance: false,
      );
      expect(visiblePlans, hasLength(1));
      expect(visiblePlans.first.scheduledAt, DateTime(2027, 1, 3, 9, 0));
      expect(visiblePlans.first.body, contains('4.500.000'));

      final privatePlans = ReminderSchedulerCalculator.computePlans(
        prefs: const ReminderPreferences(
          recurringBillsEnabled: true,
          daysBeforeDue: 2,
        ),
        now: now,
        hasLoggedToday: false,
        recurringRules: [rule],
        wallets: const [],
        hideBalance: true,
      );
      expect(privatePlans.first.body, isNot(contains('4.500.000')));
    });

    test('schedules credit card reminder ONLY when card has debt (< 0) and is active', () {
      final now = DateTime(2027, 1, 1, 10, 0);
      final debtCard = const WalletModel(
        id: 'card_1',
        name: 'Visa VIB',
        type: 'credit',
        initialBalance: 0,
        currentBalance: -3200000,
        iconKey: 'credit_card',
        colorHex: '#1E40AF',
        dueDay: 15,
      );
      final zeroCard = const WalletModel(
        id: 'card_2',
        name: 'Mastercard',
        type: 'credit',
        initialBalance: 0,
        currentBalance: 0,
        iconKey: 'credit_card',
        colorHex: '#1E40AF',
        dueDay: 15,
      );

      final plans = ReminderSchedulerCalculator.computePlans(
        prefs: const ReminderPreferences(creditDueEnabled: true, daysBeforeDue: 2),
        now: now,
        hasLoggedToday: false,
        recurringRules: const [],
        wallets: [debtCard, zeroCard],
        hideBalance: false,
      );

      expect(plans, hasLength(1));
      expect(plans.first.scheduledAt, DateTime(2027, 1, 13, 9, 0));
      expect(plans.first.body, contains('Visa VIB'));
      expect(plans.first.body, contains('3.200.000'));
    });
  });
}
