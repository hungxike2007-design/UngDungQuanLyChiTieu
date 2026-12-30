import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/core/models/budget_model.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/debt_model.dart';
import 'package:quanlychitieu_app/core/models/monthly_summary_model.dart';
import 'package:quanlychitieu_app/core/models/quick_template_model.dart';
import 'package:quanlychitieu_app/core/models/recurring_rule_model.dart';
import 'package:quanlychitieu_app/core/models/savings_goal_model.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/models/user_profile.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/features/auth/data/auth_repository.dart';
import 'package:quanlychitieu_app/features/budgets/data/budget_repository.dart';
import 'package:quanlychitieu_app/features/categories/data/category_repository.dart';
import 'package:quanlychitieu_app/features/plan/data/debt_repository.dart';
import 'package:quanlychitieu_app/features/plan/data/plan_repository.dart';
import 'package:quanlychitieu_app/features/plan/data/quick_template_repository.dart';
import 'package:quanlychitieu_app/features/reminders/data/reminder_service.dart';
import 'package:quanlychitieu_app/features/reminders/domain/reminder_scheduler_calculator.dart';
import 'package:quanlychitieu_app/features/shared_wallets/data/shared_wallet_repository.dart';
import 'package:quanlychitieu_app/features/shared_wallets/domain/shared_wallet_model.dart';
import 'package:quanlychitieu_app/features/transactions/data/transaction_repository.dart';
import 'package:quanlychitieu_app/features/wallets/data/wallet_repository.dart';

// --- Repositories ---
final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());
final walletRepositoryProvider = Provider<WalletRepository>((ref) => WalletRepository());
final categoryRepositoryProvider = Provider<CategoryRepository>((ref) => CategoryRepository());
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) => TransactionRepository());
final budgetRepositoryProvider = Provider<BudgetRepository>((ref) => BudgetRepository());
final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => PlanRepository(transactionRepository: ref.read(transactionRepositoryProvider)),
);
final sharedWalletRepositoryProvider = Provider<SharedWalletRepository>(
  (ref) => SharedWalletRepository(),
);
final debtRepositoryProvider = Provider<DebtRepository>(
  (ref) => DebtRepository(transactionRepository: ref.read(transactionRepositoryProvider)),
);
final quickTemplateRepositoryProvider = Provider<QuickTemplateRepository>(
  (ref) => QuickTemplateRepository(
    transactionRepository: ref.read(transactionRepositoryProvider),
  ),
);

// --- Auth & User Profile ---
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

final currentUidProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).value?.uid;
});

final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchUserProfile(uid);
});

// --- UI State Notifiers (Riverpod 3) ---
class SelectedYearMonthNotifier extends Notifier<String> {
  @override
  String build() {
    final firstDay = ref.read(userProfileProvider).value?.firstDayOfMonth ?? 1;
    return DateRangeHelper.billingCycleFor(DateTime.now(), firstDayOfMonth: firstDay);
  }

  void setMonth(String yearMonth) => state = yearMonth;
  void previousMonth() => state = DateRangeHelper.shiftYearMonth(state, -1);
  void nextMonth() => state = DateRangeHelper.shiftYearMonth(state, 1);
}

final selectedYearMonthProvider =
    NotifierProvider<SelectedYearMonthNotifier, String>(
  SelectedYearMonthNotifier.new,
);

class ThemeModeOverrideNotifier extends Notifier<ThemeMode?> {
  @override
  ThemeMode? build() => null;
  void set(ThemeMode mode) => state = mode;
}

final themeModeOverrideProvider =
    NotifierProvider<ThemeModeOverrideNotifier, ThemeMode?>(
  ThemeModeOverrideNotifier.new,
);

final effectiveThemeModeProvider = Provider<ThemeMode>((ref) {
  final override = ref.watch(themeModeOverrideProvider);
  if (override != null) return override;
  return ref.watch(userProfileProvider).value?.flutterThemeMode ?? ThemeMode.system;
});

class PrivacyModeOverrideNotifier extends Notifier<bool?> {
  @override
  bool? build() => null;
  void set(bool hidden) => state = hidden;
}

final privacyModeOverrideProvider =
    NotifierProvider<PrivacyModeOverrideNotifier, bool?>(
  PrivacyModeOverrideNotifier.new,
);

final isBalanceHiddenProvider = Provider<bool>((ref) {
  final override = ref.watch(privacyModeOverrideProvider);
  if (override != null) return override;
  return ref.watch(userProfileProvider).value?.hideBalance ?? false;
});

// --- Wallets ---
final walletsProvider = StreamProvider<List<WalletModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(walletRepositoryProvider).watchWallets(uid);
});

final activeWalletsProvider = Provider<List<WalletModel>>((ref) {
  final list = ref.watch(walletsProvider).value ?? const [];
  return list.where((w) => !w.isArchived).toList();
});

final walletsMapProvider = Provider<Map<String, WalletModel>>((ref) {
  final list = ref.watch(walletsProvider).value ?? const [];
  return {for (final w in list) w.id: w};
});

final totalNetWorthProvider = Provider<int>((ref) {
  final wallets = ref.watch(activeWalletsProvider);
  return wallets
      .where((w) => w.includeInTotal)
      .fold<int>(0, (sum, w) => sum + w.currentBalance);
});

// --- Categories ---
final categoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(categoryRepositoryProvider).watchCategories(uid);
});

final activeCategoriesProvider = Provider<List<CategoryModel>>((ref) {
  final list = ref.watch(categoriesProvider).value ?? const [];
  return list.where((c) => !c.isArchived).toList();
});

final categoriesMapProvider = Provider<Map<String, CategoryModel>>((ref) {
  final list = ref.watch(categoriesProvider).value ?? const [];
  return {for (final c in list) c.id: c};
});

// --- Transactions & Summaries ---
final monthTransactionsProvider = StreamProvider<List<TransactionModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  final ym = ref.watch(selectedYearMonthProvider);
  return ref.watch(transactionRepositoryProvider).watchByYearMonth(uid, ym);
});

final rangeTransactionsProvider = StreamProvider.family<
    List<TransactionModel>, ({DateTime start, DateTime end})>((ref, range) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref
      .watch(transactionRepositoryProvider)
      .watchByDateRange(uid, range.start, range.end);
});

final recentTransactionsProvider = StreamProvider<List<TransactionModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(transactionRepositoryProvider).watchRecent(uid, limit: 5);
});

final currentMonthlySummaryProvider = StreamProvider<MonthlySummaryModel>((ref) {
  final uid = ref.watch(currentUidProvider);
  final ym = ref.watch(selectedYearMonthProvider);
  if (uid == null) return Stream.value(MonthlySummaryModel.empty(ym));
  return ref.watch(transactionRepositoryProvider).watchMonthlySummary(uid, ym);
});

final sixMonthSummariesProvider = StreamProvider<List<MonthlySummaryModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  final ym = ref.watch(selectedYearMonthProvider);
  final months = DateRangeHelper.recentYearMonths(ym, 6);
  if (uid == null) {
    return Stream.value(months.map(MonthlySummaryModel.empty).toList());
  }
  return ref
      .watch(transactionRepositoryProvider)
      .watchRecentMonthlySummaries(uid, months);
});

// --- Budgets, Goals & Recurring ---
final budgetsProvider = StreamProvider<List<BudgetModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(budgetRepositoryProvider).watchBudgets(uid);
});

final savingsGoalsProvider = StreamProvider<List<SavingsGoalModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(planRepositoryProvider).watchGoals(uid);
});

final recurringRulesProvider = StreamProvider<List<RecurringRuleModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(planRepositoryProvider).watchRecurringRules(uid);
});

// --- Shared Wallets (#8) ---
final sharedWalletsProvider = StreamProvider<List<SharedWalletModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(sharedWalletRepositoryProvider).watchMySharedWallets(uid);
});

final sharedWalletDetailProvider =
    StreamProvider.family<SharedWalletModel?, String>((ref, walletId) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(sharedWalletRepositoryProvider).watchSharedWallet(walletId);
});

final sharedWalletTransactionsProvider =
    StreamProvider.family<List<SharedTransactionModel>, String>((ref, walletId) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(sharedWalletRepositoryProvider).watchTransactions(walletId);
});

// --- Automatic Smart Reminders Sync (#6) ---
final reminderSyncProvider = Provider<void>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    ReminderService.instance.cancelAll();
    return;
  }

  final profile = ref.watch(userProfileProvider).value;
  if (profile == null) return;

  final prefs = profile.reminderPreferences;
  final hideBalance = ref.watch(isBalanceHiddenProvider);
  final recentTxs = ref.watch(recentTransactionsProvider).value ?? const [];
  final rules = ref.watch(recurringRulesProvider).value ?? const [];
  final wallets = ref.watch(activeWalletsProvider);

  final now = DateTime.now();
  final hasLoggedToday = recentTxs.any(
    (t) =>
        t.transactionDate.year == now.year &&
        t.transactionDate.month == now.month &&
        t.transactionDate.day == now.day,
  );

  final plans = ReminderSchedulerCalculator.computePlans(
    prefs: prefs,
    now: now,
    hasLoggedToday: hasLoggedToday,
    recurringRules: rules,
    wallets: wallets,
    hideBalance: hideBalance,
  );

  ReminderService.instance.syncSchedules(plans);
});

final debtsProvider = StreamProvider<List<DebtModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(debtRepositoryProvider).watchDebts(uid);
});

final quickTemplatesProvider = StreamProvider<List<QuickTemplateModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(quickTemplateRepositoryProvider).watchTemplates(uid);
});
