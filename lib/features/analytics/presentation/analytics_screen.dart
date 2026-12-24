import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';
import 'package:quanlychitieu_app/core/models/monthly_summary_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/quick_add_sheet.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/widgets/transaction_tile.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String _mode = 'expense'; // expense | income
  int _touchedSliceIndex = -1;

  void _openCategoryDrilldown(String categoryId, String categoryName) {
    final txs = ref.read(monthTransactionsProvider).value ?? const [];
    final matching = txs
        .where((t) => t.categoryId == categoryId && t.type == _mode)
        .toList();
    final walletsMap = ref.read(walletsMapProvider);
    final categoriesMap = ref.read(categoriesMapProvider);
    final hideBalance = ref.read(isBalanceHiddenProvider);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$categoryName (${matching.length} giao dịch)',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: matching.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.receipt_long_outlined,
                      title: 'Không có giao dịch',
                      subtitle: 'Chưa có giao dịch chi tiết cho danh mục này.',
                    )
                  : ListView.separated(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: matching.length,
                      separatorBuilder: (_, _) => const Divider(indent: 68),
                      itemBuilder: (_, i) => TransactionTile(
                        tx: matching[i],
                        walletsMap: walletsMap,
                        categoriesMap: categoriesMap,
                        hideBalance: hideBalance,
                        onTap: () {
                          Navigator.pop(ctx);
                          showQuickAddSheet(
                            context,
                            initialTransaction: matching[i],
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final selectedYm = ref.watch(selectedYearMonthProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final summary = ref.watch(currentMonthlySummaryProvider).value ??
        MonthlySummaryModel.empty(selectedYm);
    final sixMonths =
        ref.watch(sixMonthSummariesProvider).value ?? const <MonthlySummaryModel>[];
    final categoriesMap = ref.watch(categoriesMapProvider);

    final categoryTotals = _mode == 'expense'
        ? summary.expenseByCategory
        : summary.incomeByCategory;
    final total = _mode == 'expense' ? summary.totalExpense : summary.totalIncome;

    final sortedEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final touchedEntry = (_touchedSliceIndex >= 0 &&
            _touchedSliceIndex < sortedEntries.length)
        ? sortedEntries[_touchedSliceIndex]
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Báo cáo & Thống kê'),
        actions: [
          IconButton(
            onPressed: () =>
                ref.read(selectedYearMonthProvider.notifier).previousMonth(),
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
          ),
          Center(
            child: Text(
              DateRangeHelper.formatYearMonthLabel(selectedYm),
              style: theme.textTheme.labelLarge,
            ),
          ),
          IconButton(
            onPressed: () =>
                ref.read(selectedYearMonthProvider.notifier).nextMonth(),
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // 3 KPI Summary Cards
              Row(
                children: [
                  Expanded(
                    child: _KpiTile(
                      label: 'Tổng thu',
                      amount: summary.totalIncome,
                      type: 'income',
                      hidden: hideBalance,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _KpiTile(
                      label: 'Tổng chi',
                      amount: summary.totalExpense,
                      type: 'expense',
                      hidden: hideBalance,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _KpiTile(
                      label: 'Dòng tiền ròng',
                      amount: summary.netFlow,
                      showPlusSign: true,
                      hidden: hideBalance,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Mode toggle
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Cơ cấu Chi tiêu')),
                  ButtonSegment(value: 'income', label: Text('Cơ cấu Thu nhập')),
                ],
                selected: {_mode},
                onSelectionChanged: (v) => setState(() {
                  _mode = v.first;
                  _touchedSliceIndex = -1;
                }),
              ),
              const SizedBox(height: 16),

              // Donut Chart Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _mode == 'expense'
                            ? 'Phân bổ chi tiêu theo danh mục'
                            : 'Phân bổ thu nhập theo danh mục',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      if (sortedEntries.isEmpty || total <= 0)
                        EmptyStateView(
                          icon: Icons.pie_chart_outline_rounded,
                          title: 'Chưa có dữ liệu kỳ này',
                          subtitle:
                              'Ghi chép thu chi để xem biểu đồ phân bổ tự động.',
                          actionLabel: 'Ghi giao dịch',
                          onAction: () => showQuickAddSheet(context),
                        )
                      else ...[
                        SizedBox(
                          height: 220,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(
                                PieChartData(
                                  centerSpaceRadius: 62,
                                  sectionsSpace: 2,
                                  pieTouchData: PieTouchData(
                                    touchCallback: (event, response) {
                                      if (!event.isInterestedForInteractions ||
                                          response == null ||
                                          response.touchedSection == null) {
                                        setState(() => _touchedSliceIndex = -1);
                                        return;
                                      }
                                      setState(() {
                                        _touchedSliceIndex = response
                                            .touchedSection!.touchedSectionIndex;
                                      });
                                    },
                                  ),
                                  sections: [
                                    for (var i = 0;
                                        i < sortedEntries.length;
                                        i++)
                                      PieChartSectionData(
                                        value: sortedEntries[i].value.toDouble(),
                                        color: IconRegistry.parseColor(
                                          categoriesMap[sortedEntries[i].key]
                                                  ?.colorHex ??
                                              '#64748B',
                                        ),
                                        radius: i == _touchedSliceIndex
                                            ? 42
                                            : 34,
                                        showTitle: false,
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    touchedEntry != null
                                        ? (categoriesMap[touchedEntry.key]
                                                ?.name ??
                                            'Danh mục')
                                        : (_mode == 'expense'
                                            ? 'Tổng chi'
                                            : 'Tổng thu'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    CurrencyFormatter.formatCompact(
                                      touchedEntry?.value ?? total,
                                      hidden: hideBalance,
                                    ),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures:
                                          AppTypography.tabularFeatures,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 8),
                        // Top categories breakdown list (clickable drilldown)
                        for (final entry in sortedEntries) ...[
                          _CategoryBreakdownRow(
                            categoryName:
                                categoriesMap[entry.key]?.name ?? 'Khác',
                            iconKey: categoriesMap[entry.key]?.iconKey ??
                                'dots_three_circle',
                            colorHex: categoriesMap[entry.key]?.colorHex ??
                                '#64748B',
                            amount: entry.value,
                            ratio: total > 0 ? entry.value / total : 0,
                            hidden: hideBalance,
                            onTap: () => _openCategoryDrilldown(
                              entry.key,
                              categoriesMap[entry.key]?.name ?? 'Khác',
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 6-Month Bar Chart Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'So sánh Thu – Chi (6 tháng)',
                            style: theme.textTheme.titleMedium,
                          ),
                          const Spacer(),
                          _LegendDot(color: colors.income, label: 'Thu'),
                          const SizedBox(width: 10),
                          _LegendDot(color: colors.expense, label: 'Chi'),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 210,
                        child: _SixMonthBarChart(
                          summaries: sixMonths,
                          incomeColor: colors.income,
                          expenseColor: colors.expense,
                          borderColor: colors.subtleBorder,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.amount,
    this.type,
    this.showPlusSign = false,
    required this.hidden,
  });

  final String label;
  final int amount;
  final String? type;
  final bool showPlusSign;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 6),
            AmountText(
              amount: amount,
              type: type,
              showPlusSign: showPlusSign,
              hidden: hidden,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  const _CategoryBreakdownRow({
    required this.categoryName,
    required this.iconKey,
    required this.colorHex,
    required this.amount,
    required this.ratio,
    required this.hidden,
    required this.onTap,
  });

  final String categoryName;
  final String iconKey;
  final String colorHex;
  final int amount;
  final double ratio;
  final bool hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = IconRegistry.parseColor(colorHex);
    final pct = (ratio * 100).toStringAsFixed(1);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            CategoryIconBadge(
              iconKey: iconKey,
              colorHex: colorHex,
              size: 38,
              iconSize: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatVnd(amount, hidden: hidden),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTypography.tabularFeatures,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            minHeight: 6,
                            value: ratio.clamp(0.0, 1.0),
                            backgroundColor: color.withValues(alpha: 0.14),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '$pct%',
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontFeatures: AppTypography.tabularFeatures,
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _SixMonthBarChart extends StatelessWidget {
  const _SixMonthBarChart({
    required this.summaries,
    required this.incomeColor,
    required this.expenseColor,
    required this.borderColor,
  });

  final List<MonthlySummaryModel> summaries;
  final Color incomeColor;
  final Color expenseColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    if (summaries.isEmpty) return const SizedBox.shrink();

    var maxVal = 0;
    for (final s in summaries) {
      if (s.totalIncome > maxVal) maxVal = s.totalIncome;
      if (s.totalExpense > maxVal) maxVal = s.totalExpense;
    }
    final maxY = maxVal == 0 ? 1000000.0 : (maxVal * 1.2);

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: borderColor, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (value, meta) {
                if (value == 0) return const SizedBox.shrink();
                return Text(
                  CurrencyFormatter.formatCompact(value.round()),
                  style: Theme.of(context).textTheme.labelSmall,
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i < 0 || i >= summaries.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    DateRangeHelper.formatShortMonth(summaries[i].yearMonth),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < summaries.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: [
                BarChartRodData(
                  toY: summaries[i].totalIncome.toDouble(),
                  color: incomeColor,
                  width: 10,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
                BarChartRodData(
                  toY: summaries[i].totalExpense.toDouble(),
                  color: expenseColor,
                  width: 10,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
