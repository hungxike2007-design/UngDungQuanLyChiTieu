import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/core/models/budget_model.dart';
import 'package:quanlychitieu_app/core/models/monthly_summary_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:quanlychitieu_app/features/plan/presentation/quick_templates_screen.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/quick_add_sheet.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/smart_quick_input_sheet.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/widgets/transaction_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final uid = ref.watch(currentUidProvider);
    final profile = ref.watch(userProfileProvider).value;
    final selectedYm = ref.watch(selectedYearMonthProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final totalNetWorth = ref.watch(totalNetWorthProvider);
    final activeWallets = ref.watch(activeWalletsProvider);
    final walletsMap = ref.watch(walletsMapProvider);
    final categoriesMap = ref.watch(categoriesMapProvider);
    final summaryAsync = ref.watch(currentMonthlySummaryProvider);
    final recentAsync = ref.watch(recentTransactionsProvider);
    final templates = ref.watch(quickTemplatesProvider).value ?? const [];
    final budgets = ref.watch(budgetsProvider).value ?? const <BudgetModel>[];

    final summary = summaryAsync.value ?? MonthlySummaryModel.empty(selectedYm);

    // Lọc ngân sách áp dụng cho tháng hiện tại (ưu tiên ngân sách tổng lên đầu)
    final activeBudgets = (budgets
            .where((b) => b.yearMonth == selectedYm || b.yearMonth == 'recurring')
            .toList()
          ..sort((a, b) => (a.isOverall ? 0 : 1).compareTo(b.isOverall ? 0 : 1)))
        .take(3)
        .toList();

    final displayName = profile?.displayName ?? 'Bạn';

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'dashboard_voice_fab',
        tooltip: 'Nhập nhanh bằng giọng nói',
        onPressed: () async {
          final draft = await showSmartQuickInputSheet(
            context,
            autoStartListening: true,
          );
          if (draft != null && context.mounted) {
            await showQuickAddSheet(context, initialDraft: draft);
          }
        },
        backgroundColor: theme.colorScheme.secondaryContainer,
        foregroundColor: theme.colorScheme.onSecondaryContainer,
        child: const Icon(Icons.mic_rounded),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Xin chào, $displayName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tổng quan tài chính cá nhân',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    // Month switcher chip
                    Container(
                      decoration: BoxDecoration(
                        color: colors.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.subtleBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Tháng trước',
                            onPressed: () => ref
                                .read(selectedYearMonthProvider.notifier)
                                .previousMonth(),
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              size: 16,
                            ),
                          ),
                          Text(
                            DateRangeHelper.formatYearMonthLabel(selectedYm),
                            style: theme.textTheme.labelLarge,
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Tháng sau',
                            onPressed: () => ref
                                .read(selectedYearMonthProvider.notifier)
                                .nextMonth(),
                            icon: const Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hero Card Tổng tài sản
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.heroGradientStart, colors.heroGradientEnd],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Tổng tài sản',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: hideBalance ? 'Hiện số dư' : 'Ẩn số dư',
                            onPressed: () {
                              final next = !hideBalance;
                              ref
                                  .read(privacyModeOverrideProvider.notifier)
                                  .set(next);
                              if (uid != null) {
                                ref
                                    .read(authRepositoryProvider)
                                    .updateSettings(uid, hideBalance: next);
                              }
                            },
                            icon: Icon(
                              hideBalance
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      AmountText(
                        amount: totalNetWorth,
                        hidden: hideBalance,
                        color: Colors.white,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _HeroMetricPill(
                              icon: Icons.south_west_rounded,
                              iconColor: const Color(0xFF34D399),
                              label: 'Thu nhập',
                              value: CurrencyFormatter.formatVnd(
                                summary.totalIncome,
                                showPlusSign: true,
                                hidden: hideBalance,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _HeroMetricPill(
                              icon: Icons.north_east_rounded,
                              iconColor: const Color(0xFFFCA5A5),
                              label: 'Chi tiêu',
                              value: CurrencyFormatter.formatVnd(
                                -summary.totalExpense,
                                hidden: hideBalance,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Wallets Carousel
                Row(
                  children: [
                    Text('Ví của tôi', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.push('/wallets'),
                      child: const Text('Quản lý'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: activeWallets.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, index) {
                      if (index == activeWallets.length) {
                        return InkWell(
                          onTap: () => context.push('/wallets'),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 120,
                            decoration: BoxDecoration(
                              color: colors.cardBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: colors.subtleBorder),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 26,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Thêm ví',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final wallet = activeWallets[index];
                      return InkWell(
                        onTap: () => context.push('/wallets'),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 170,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.cardBackground,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colors.subtleBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CategoryIconBadge(
                                    iconKey: wallet.iconKey,
                                    colorHex: wallet.colorHex,
                                    size: 32,
                                    iconSize: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      wallet.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                wallet.typeLabel,
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: 2),
                              AmountText(
                                amount: wallet.currentBalance,
                                hidden: hideBalance,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Quick Templates 1-tap
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text('Ghi nhanh 1 chạm', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.push('/quick-templates'),
                      child: const Text('Quản lý'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (templates.isEmpty)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.bolt_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: const Text('Tạo mẫu chi tiêu nhanh'),
                      subtitle: const Text(
                        'Ghi Cà phê, Ăn trưa, Đổ xăng chỉ với 1 chạm.',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/quick-templates'),
                    ),
                  )
                else
                  SizedBox(
                    height: 68,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: templates.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, index) {
                        final t = templates[index];
                        final cat = t.categoryId != null
                            ? categoriesMap[t.categoryId]
                            : null;
                        return InkWell(
                          onTap: () => triggerOneTapTemplate(context, ref, t),
                          onLongPress: () => showQuickTemplateEditorSheet(
                            context,
                            existing: t,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: colors.cardBackground,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colors.subtleBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CategoryIconBadge(
                                  iconKey: cat?.iconKey ?? t.iconKey,
                                  colorHex: cat?.colorHex ?? t.colorHex,
                                  size: 36,
                                  iconSize: 18,
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.title,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    AmountText(
                                      amount: t.isIncome ? t.amount : -t.amount,
                                      hidden: hideBalance,
                                      showPlusSign: true,
                                      color: t.isIncome
                                          ? colors.income
                                          : colors.expense,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Budgets Highlights
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text('Ngân sách tháng', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.push('/budgets'),
                      child: const Text('Thiết lập'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (activeBudgets.isEmpty)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.track_changes_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: const Text('Chưa có hạn mức ngân sách'),
                      subtitle: const Text(
                        'Đặt giới hạn chi tiêu để nhận cảnh báo sớm khi sắp vượt mức.',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/budgets'),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          for (var i = 0; i < activeBudgets.length; i++) ...[
                            _BudgetMiniBar(
                              budget: activeBudgets[i],
                              spent: activeBudgets[i].isOverall
                                  ? summary.totalExpense
                                  : (summary.expenseByCategory[
                                          activeBudgets[i].categoryId] ??
                                      0),
                              label: activeBudgets[i].isOverall
                                  ? 'Tổng chi tiêu tháng'
                                  : (categoriesMap[activeBudgets[i].categoryId]
                                          ?.name ??
                                      'Danh mục'),
                              hideBalance: hideBalance,
                            ),
                            if (i < activeBudgets.length - 1)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Divider(),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),

                // Recent Transactions
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text(
                      'Giao dịch gần đây',
                      style: theme.textTheme.titleMedium,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.go('/transactions'),
                      child: const Text('Xem tất cả'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                recentAsync.when(
                  loading: () => const LoadingSkeletonList(itemCount: 3),
                  error: (e, _) => ErrorStateView(message: e.toString()),
                  data: (txs) {
                    if (txs.isEmpty) {
                      return Card(
                        child: EmptyStateView(
                          icon: Icons.receipt_long_outlined,
                          title: 'Chưa có giao dịch nào',
                          subtitle:
                              'Bấm nút + ở giữa thanh điều hướng để ghi khoản thu chi đầu tiên.',
                          actionLabel: 'Ghi giao dịch đầu tiên',
                          onAction: () => showQuickAddSheet(context),
                        ),
                      );
                    }
                    return Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < txs.length; i++) ...[
                            TransactionTile(
                              tx: txs[i],
                              walletsMap: walletsMap,
                              categoriesMap: categoriesMap,
                              hideBalance: hideBalance,
                              onTap: () => showQuickAddSheet(
                                context,
                                initialTransaction: txs[i],
                              ),
                            ),
                            if (i < txs.length - 1)
                              const Divider(indent: 70),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroMetricPill extends StatelessWidget {
  const _HeroMetricPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontFeatures: AppTypography.tabularFeatures,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetMiniBar extends StatelessWidget {
  const _BudgetMiniBar({
    required this.budget,
    required this.spent,
    required this.label,
    required this.hideBalance,
  });

  final BudgetModel budget;
  final int spent;
  final String label;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ratio = budget.amountLimit <= 0 ? 0.0 : spent / budget.amountLimit;
    final pct = (ratio * 100).round();
    final barColor = ratio >= 1.0
        ? colors.expense
        : (ratio >= (budget.alertThreshold / 100.0)
            ? colors.warning
            : colors.income);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            Text(
              '$pct%',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: barColor,
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: ratio.clamp(0.0, 1.0),
            backgroundColor: barColor.withValues(alpha: 0.14),
            valueColor: AlwaysStoppedAnimation(barColor),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Đã chi: ${CurrencyFormatter.formatVnd(spent, hidden: hideBalance)}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            Text(
              'Hạn mức: ${CurrencyFormatter.formatVnd(budget.amountLimit, hidden: hideBalance)}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ],
    );
  }
}
