import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/quick_add_sheet.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/widgets/transaction_tile.dart';
import 'package:uuid/uuid.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key, this.initialCategoryFilter});

  final String? initialCategoryFilter;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  static const _uuid = Uuid();

  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _typeFilter = 'all'; // all | expense | income | transfer
  String _periodMode = 'month'; // month | 7d | 30d | quarter | custom
  DateTimeRange? _customRange;
  String? _walletFilter;
  String? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _categoryFilter = widget.initialCategoryFilter;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _deleteWithUndo(TransactionModel tx) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final repo = ref.read(transactionRepositoryProvider);
    await repo.deleteTransaction(uid, tx);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: const Text('Đã xóa giao dịch'),
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () {
              repo.restoreTransaction(uid, tx);
            },
          ),
        ),
      );
  }

  Future<void> _duplicate(TransactionModel tx) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final firstDay = ref.read(userProfileProvider).value?.firstDayOfMonth ?? 1;
    final now = DateTime.now();
    final copy = tx.copyWith(
      id: _uuid.v4(),
      transactionDate: now,
      yearMonth: DateRangeHelper.billingCycleFor(
        now,
        firstDayOfMonth: firstDay,
      ),
    );
    await ref.read(transactionRepositoryProvider).addTransaction(uid, copy);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã nhân bản giao dịch vào hôm nay')),
      );
    }
  }

  void _showTxActions(TransactionModel tx) {
    final colors = context.appColors;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Chỉnh sửa giao dịch'),
              onTap: () {
                Navigator.pop(ctx);
                showQuickAddSheet(context, initialTransaction: tx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.content_copy_rounded),
              title: const Text('Nhân bản vào hôm nay'),
              onTap: () {
                Navigator.pop(ctx);
                _duplicate(tx);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: colors.expense),
              title: Text(
                'Xóa giao dịch',
                style: TextStyle(color: colors.expense),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _deleteWithUndo(tx);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  ({DateTime start, DateTime end})? get _activeDateRange {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (_periodMode) {
      '7d' => (start: today.subtract(const Duration(days: 6)), end: today),
      '30d' => (start: today.subtract(const Duration(days: 29)), end: today),
      'quarter' => (
          start: DateTime(today.year, ((today.month - 1) ~/ 3) * 3 + 1, 1),
          end: today,
        ),
      'custom' when _customRange != null => (
          start: DateTime(
            _customRange!.start.year,
            _customRange!.start.month,
            _customRange!.start.day,
          ),
          end: DateTime(
            _customRange!.end.year,
            _customRange!.end.month,
            _customRange!.end.day,
          ),
        ),
      _ => null,
    };
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _customRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 6)),
            end: now,
          ),
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _periodMode = 'custom';
      });
    }
  }

  String _formatShortDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final selectedYm = ref.watch(selectedYearMonthProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final activeRange = _activeDateRange;
    final txsAsync = activeRange == null
        ? ref.watch(monthTransactionsProvider)
        : ref.watch(rangeTransactionsProvider(activeRange));
    final wallets = ref.watch(activeWalletsProvider);
    final walletsMap = ref.watch(walletsMapProvider);
    final categoriesMap = ref.watch(categoriesMapProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sổ giao dịch'),
        actions: [
          if (_periodMode == 'month') ...[
            IconButton(
              tooltip: 'Tháng trước',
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
              tooltip: 'Tháng sau',
              onPressed: () =>
                  ref.read(selectedYearMonthProvider.notifier).nextMonth(),
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
            ),
          ] else if (activeRange != null) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  '${_formatShortDate(activeRange.start)} – ${_formatShortDate(activeRange.end)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              // Search + Filter Chips
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) =>
                          setState(() => _searchQuery = v.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Tìm theo ghi chú, danh mục, ví, #tag...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchQuery = '');
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final item in const [
                            ('month', 'Theo tháng'),
                            ('7d', '7 ngày'),
                            ('30d', '30 ngày'),
                            ('quarter', 'Quý này'),
                          ]) ...[
                            ChoiceChip(
                              label: Text(item.$2),
                              selected: _periodMode == item.$1,
                              onSelected: (_) =>
                                  setState(() => _periodMode = item.$1),
                            ),
                            const SizedBox(width: 8),
                          ],
                          ActionChip(
                            avatar: const Icon(Icons.date_range_rounded, size: 16),
                            label: Text(
                              _periodMode == 'custom' && _customRange != null
                                  ? '${_formatShortDate(_customRange!.start)}-${_formatShortDate(_customRange!.end)}'
                                  : 'Tùy chọn',
                            ),
                            backgroundColor: _periodMode == 'custom'
                                ? theme.colorScheme.primary
                                    .withValues(alpha: 0.14)
                                : null,
                            onPressed: _pickCustomRange,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final item in const [
                            ('all', 'Tất cả'),
                            ('expense', 'Chi tiêu'),
                            ('income', 'Thu nhập'),
                            ('transfer', 'Chuyển ví'),
                          ]) ...[
                            ChoiceChip(
                              label: Text(item.$2),
                              selected: _typeFilter == item.$1,
                              onSelected: (_) =>
                                  setState(() => _typeFilter = item.$1),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (wallets.isNotEmpty)
                            InputChip(
                              label: Text(
                                _walletFilter == null
                                    ? 'Tất cả ví'
                                    : (walletsMap[_walletFilter]?.name ?? 'Ví'),
                              ),
                              selected: _walletFilter != null,
                              onDeleted: _walletFilter == null
                                  ? null
                                  : () => setState(() => _walletFilter = null),
                              onPressed: () async {
                                final picked = await showModalBottomSheet<String>(
                                  context: context,
                                  builder: (ctx) => SafeArea(
                                    child: ListView(
                                      shrinkWrap: true,
                                      children: [
                                        ListTile(
                                          title: const Text('Tất cả ví'),
                                          onTap: () => Navigator.pop(ctx, ''),
                                        ),
                                        ...wallets.map(
                                          (w) => ListTile(
                                            title: Text(w.name),
                                            onTap: () =>
                                                Navigator.pop(ctx, w.id),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                                if (picked != null && mounted) {
                                  setState(
                                    () => _walletFilter =
                                        picked.isEmpty ? null : picked,
                                  );
                                }
                              },
                            ),
                          if (_categoryFilter != null) ...[
                            const SizedBox(width: 8),
                            InputChip(
                              label: Text(
                                categoriesMap[_categoryFilter]?.name ??
                                    'Danh mục',
                              ),
                              selected: true,
                              onDeleted: () =>
                                  setState(() => _categoryFilter = null),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Transaction List
              Expanded(
                child: txsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: LoadingSkeletonList(itemCount: 5),
                  ),
                  error: (e, _) => ErrorStateView(message: e.toString()),
                  data: (allTxs) {
                    final filtered = allTxs.where((tx) {
                      if (_typeFilter != 'all' && tx.type != _typeFilter) {
                        return false;
                      }
                      if (_walletFilter != null &&
                          tx.walletId != _walletFilter &&
                          tx.toWalletId != _walletFilter) {
                        return false;
                      }
                      if (_categoryFilter != null &&
                          tx.categoryId != _categoryFilter) {
                        return false;
                      }
                      if (_searchQuery.isNotEmpty) {
                        final catName =
                            (categoriesMap[tx.categoryId]?.name ?? '')
                                .toLowerCase();
                        final wName =
                            (walletsMap[tx.walletId]?.name ?? '').toLowerCase();
                        final note = tx.note.toLowerCase();
                        final tags = tx.tags.join(' ').toLowerCase();
                        final amt = tx.amount.toString();
                        if (!catName.contains(_searchQuery) &&
                            !wName.contains(_searchQuery) &&
                            !note.contains(_searchQuery) &&
                            !tags.contains(_searchQuery) &&
                            !amt.contains(_searchQuery)) {
                          return false;
                        }
                      }
                      return true;
                    }).toList();

                    final hasFilter = _searchQuery.isNotEmpty ||
                        _typeFilter != 'all' ||
                        _walletFilter != null ||
                        _categoryFilter != null;

                    final monthlySummary = activeRange == null
                        ? ref.watch(currentMonthlySummaryProvider).value
                        : null;

                    final totalIncome = !hasFilter && monthlySummary != null
                        ? monthlySummary.totalIncome
                        : filtered
                            .where((t) => t.isIncome)
                            .fold<int>(0, (s, t) => s + t.amount);
                    final totalExpense = !hasFilter && monthlySummary != null
                        ? monthlySummary.totalExpense
                        : filtered
                            .where((t) => t.isExpense)
                            .fold<int>(0, (s, t) => s + t.amount);
                    final netFlow = totalIncome - totalExpense;

                    if (filtered.isEmpty) {
                      return EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: 'Không có giao dịch nào',
                        subtitle: _searchQuery.isNotEmpty ||
                                _typeFilter != 'all' ||
                                _walletFilter != null ||
                                _categoryFilter != null
                            ? 'Thử thay đổi bộ lọc hoặc từ khóa tìm kiếm.'
                            : 'Chưa có khoản thu chi nào trong ${DateRangeHelper.formatYearMonthLabel(selectedYm)}.',
                        actionLabel: 'Thêm giao dịch',
                        onAction: () => showQuickAddSheet(context),
                      );
                    }

                    // Nhóm theo ngày (YYYY-MM-DD)
                    final grouped = <String, List<TransactionModel>>{};
                    for (final tx in filtered) {
                      final d = tx.transactionDate;
                      final key =
                          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                      grouped.putIfAbsent(key, () => []).add(tx);
                    }
                    final dayKeys = grouped.keys.toList();

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: dayKeys.length + 1,
                      itemBuilder: (_, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _SummaryMiniCol(
                                        label: 'Thu nhập',
                                        amount: totalIncome,
                                        type: 'income',
                                        hidden: hideBalance,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 30,
                                      color: colors.subtleBorder,
                                    ),
                                    Expanded(
                                      child: _SummaryMiniCol(
                                        label: 'Chi tiêu',
                                        amount: totalExpense,
                                        type: 'expense',
                                        hidden: hideBalance,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 30,
                                      color: colors.subtleBorder,
                                    ),
                                    Expanded(
                                      child: _SummaryMiniCol(
                                        label: 'Chênh lệch',
                                        amount: netFlow,
                                        showPlusSign: true,
                                        hidden: hideBalance,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }

                        final dayTxs = grouped[dayKeys[index - 1]]!;
                        final dayDate = dayTxs.first.transactionDate;
                        final dayNet = dayTxs.fold<int>(0, (s, t) {
                          if (t.isIncome) return s + t.amount;
                          if (t.isExpense) return s - t.amount;
                          return s;
                        });

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: colors.subtleBorder,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        DateRangeHelper.formatDayHeader(dayDate),
                                        style: theme.textTheme.labelLarge,
                                      ),
                                      const Spacer(),
                                      AmountText(
                                        amount: dayNet,
                                        showPlusSign: true,
                                        hidden: hideBalance,
                                        color: dayNet >= 0
                                            ? colors.income
                                            : colors.expense,
                                        style: theme.textTheme.labelLarge,
                                      ),
                                    ],
                                  ),
                                ),
                                for (var i = 0; i < dayTxs.length; i++) ...[
                                  TransactionTile(
                                    tx: dayTxs[i],
                                    walletsMap: walletsMap,
                                    categoriesMap: categoriesMap,
                                    hideBalance: hideBalance,
                                    onTap: () => showQuickAddSheet(
                                      context,
                                      initialTransaction: dayTxs[i],
                                    ),
                                    onLongPress: () =>
                                        _showTxActions(dayTxs[i]),
                                  ),
                                  if (i < dayTxs.length - 1)
                                    const Divider(indent: 70),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMiniCol extends StatelessWidget {
  const _SummaryMiniCol({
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
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        AmountText(
          amount: amount,
          type: type,
          showPlusSign: showPlusSign,
          hidden: hidden,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
        ),
      ],
    );
  }
}
