import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/core/models/budget_model.dart';
import 'package:quanlychitieu_app/core/models/monthly_summary_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:uuid/uuid.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final selectedYm = ref.watch(selectedYearMonthProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final summary = ref.watch(currentMonthlySummaryProvider).value ??
        MonthlySummaryModel.empty(selectedYm);
    final allBudgets = ref.watch(budgetsProvider).value ?? const <BudgetModel>[];
    final categoriesMap = ref.watch(categoriesMapProvider);

    final activeBudgets = allBudgets
        .where((b) => b.yearMonth == selectedYm || b.yearMonth == 'recurring')
        .toList()
      ..sort((a, b) => (a.isOverall ? 0 : 1).compareTo(b.isOverall ? 0 : 1));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ngân sách chi tiêu'),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, selectedYm),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm ngân sách'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: activeBudgets.isEmpty
              ? EmptyStateView(
                  icon: Icons.track_changes_rounded,
                  title: 'Chưa có ngân sách tháng này',
                  subtitle:
                      'Đặt hạn mức chi cho cả tháng hoặc từng danh mục để kiểm soát chi tiêu hiệu quả.',
                  actionLabel: 'Tạo ngân sách đầu tiên',
                  onAction: () => _openEditor(context, selectedYm),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: activeBudgets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final budget = activeBudgets[index];
                    final cat = budget.categoryId != null
                        ? categoriesMap[budget.categoryId]
                        : null;
                    final spent = budget.isOverall
                        ? summary.totalExpense
                        : (summary.expenseByCategory[budget.categoryId] ?? 0);
                    final remaining = budget.amountLimit - spent;
                    final ratio = budget.amountLimit <= 0
                        ? 0.0
                        : spent / budget.amountLimit;
                    final pct = (ratio * 100).round();

                    final (statusColor, statusText) = ratio >= 1.0
                        ? (colors.expense, 'Vượt hạn mức')
                        : (ratio >= (budget.alertThreshold / 100.0)
                            ? (colors.warning, 'Sắp vượt mức')
                            : (colors.income, 'Trong tầm kiểm soát'));

                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openEditor(
                          context,
                          selectedYm,
                          existing: budget,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (budget.isOverall)
                                    CategoryIconBadge(
                                      iconKey: 'target',
                                      colorHex: '#1E40AF',
                                    )
                                  else
                                    CategoryIconBadge(
                                      iconKey:
                                          cat?.iconKey ?? 'dots_three_circle',
                                      colorHex: cat?.colorHex ?? '#64748B',
                                    ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          budget.isOverall
                                              ? 'Ngân sách tổng tháng'
                                              : (cat?.name ?? 'Danh mục'),
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        Text(
                                          budget.yearMonth == 'recurring'
                                              ? 'Lặp lại hằng tháng'
                                              : DateRangeHelper
                                                  .formatYearMonthLabel(
                                                  budget.yearMonth,
                                                ),
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$pct% • $statusText',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: statusColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  minHeight: 10,
                                  value: ratio.clamp(0.0, 1.0),
                                  backgroundColor:
                                      statusColor.withValues(alpha: 0.14),
                                  valueColor:
                                      AlwaysStoppedAnimation(statusColor),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Đã chi: ${CurrencyFormatter.formatVnd(spent, hidden: hideBalance)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontFeatures:
                                          AppTypography.tabularFeatures,
                                    ),
                                  ),
                                  Text(
                                    remaining >= 0
                                        ? 'Còn lại: ${CurrencyFormatter.formatVnd(remaining, hidden: hideBalance)}'
                                        : 'Vượt: ${CurrencyFormatter.formatVnd(remaining.abs(), hidden: hideBalance)}',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: remaining >= 0
                                          ? colors.income
                                          : colors.expense,
                                      fontFeatures:
                                          AppTypography.tabularFeatures,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    String selectedYm, {
    BudgetModel? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BudgetEditorSheet(
        selectedYm: selectedYm,
        existing: existing,
      ),
    );
  }
}

class _BudgetEditorSheet extends ConsumerStatefulWidget {
  const _BudgetEditorSheet({
    required this.selectedYm,
    this.existing,
  });

  final String selectedYm;
  final BudgetModel? existing;

  @override
  ConsumerState<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends ConsumerState<_BudgetEditorSheet> {
  static const _uuid = Uuid();
  late TextEditingController _amountCtrl;
  String? _categoryId; // null = overall
  late bool _isRecurring;
  late double _alertThreshold;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _amountCtrl = TextEditingController(
      text: b != null ? b.amountLimit.toString() : '',
    );
    _categoryId = b?.categoryId;
    _isRecurring = (b?.yearMonth ?? 'recurring') == 'recurring';
    _alertThreshold = (b?.alertThreshold ?? 80).toDouble();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final uid = ref.read(currentUidProvider);
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (uid == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập hạn mức lớn hơn 0')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final budget = BudgetModel(
        id: widget.existing?.id ?? _uuid.v4(),
        categoryId: _categoryId,
        amountLimit: amount,
        yearMonth: _isRecurring ? 'recurring' : widget.selectedYm,
        alertThreshold: _alertThreshold.round(),
      );
      await ref
          .read(budgetRepositoryProvider)
          .saveBudget(uid, budget, isNew: !_isEditing);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu ngân sách: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final expenseCategories = ref
        .watch(activeCategoriesProvider)
        .where((c) => c.type == 'expense')
        .toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _isEditing ? 'Sửa ngân sách' : 'Thêm ngân sách mới',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              if (_isEditing)
                IconButton(
                  onPressed: () async {
                    final uid = ref.read(currentUidProvider);
                    if (uid != null) {
                      await ref
                          .read(budgetRepositoryProvider)
                          .deleteBudget(uid, widget.existing!.id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.expense,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Áp dụng cho'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Tổng chi tiêu toàn tháng'),
              ),
              ...expenseCategories.map(
                (c) => DropdownMenuItem<String?>(
                  value: c.id,
                  child: Text(c.name),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Hạn mức chi tiêu (VND)',
              hintText: 'VD: 5000000',
              suffixText: '₫',
            ),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Lặp lại tự động mỗi tháng'),
            value: _isRecurring,
            onChanged: (v) => setState(() => _isRecurring = v),
          ),
          Row(
            children: [
              Text(
                'Cảnh báo khi đạt ${_alertThreshold.round()}%',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Expanded(
                child: Slider(
                  value: _alertThreshold,
                  min: 50,
                  max: 95,
                  divisions: 9,
                  onChanged: (v) => setState(() => _alertThreshold = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(_isEditing ? 'Lưu thay đổi' : 'Tạo ngân sách'),
            ),
          ),
        ],
        ),
      ),
    );
  }
}
