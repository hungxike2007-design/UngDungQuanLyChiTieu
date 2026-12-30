import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/core/models/debt_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:uuid/uuid.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  String _filter = 'all'; // all | lend | borrow

  @override
  Widget build(BuildContext context) {
    final debts = ref.watch(debtsProvider).value ?? const <DebtModel>[];
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final colors = context.appColors;
    final theme = Theme.of(context);

    final totalLend = debts
        .where((d) => d.isLend && !d.isSettled)
        .fold<int>(0, (s, d) => s + d.remainingAmount);
    final totalBorrow = debts
        .where((d) => d.isBorrow && !d.isSettled)
        .fold<int>(0, (s, d) => s + d.remainingAmount);

    final filtered = debts.where((d) {
      if (_filter == 'all') return true;
      return d.type == _filter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Sổ nợ & Cho vay')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openDebtEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm khoản nợ'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Đang cho vay',
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: 4),
                              AmountText(
                                amount: totalLend,
                                hidden: hideBalance,
                                color: colors.income,
                                style: theme.textTheme.titleMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Đang đi vay',
                                style: theme.textTheme.labelSmall,
                              ),
                              const SizedBox(height: 4),
                              AmountText(
                                amount: totalBorrow,
                                hidden: hideBalance,
                                color: colors.expense,
                                style: theme.textTheme.titleMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'all', label: Text('Tất cả')),
                      ButtonSegment(value: 'lend', label: Text('Cho vay')),
                      ButtonSegment(value: 'borrow', label: Text('Đi vay')),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (v) => setState(() => _filter = v.first),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateView(
                        icon: Icons.handshake_outlined,
                        title: 'Chưa có khoản nợ nào',
                        subtitle:
                            'Theo dõi các khoản cho vay hoặc đi vay và ghi nhận trả nợ tự động vào ví.',
                        actionLabel: 'Thêm khoản đầu tiên',
                        onAction: () => _openDebtEditor(context),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final d = filtered[i];
                          final accent = d.isLend ? colors.income : colors.expense;
                          final dueStr = d.dueDate != null
                              ? '${d.dueDate!.day.toString().padLeft(2, '0')}/${d.dueDate!.month.toString().padLeft(2, '0')}/${d.dueDate!.year}'
                              : null;

                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _openDebtEditor(context, existing: d),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor:
                                              accent.withValues(alpha: 0.14),
                                          child: Icon(
                                            d.isLend
                                                ? Icons.call_made_rounded
                                                : Icons.call_received_rounded,
                                            color: accent,
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                d.personName,
                                                style:
                                                    theme.textTheme.titleSmall,
                                              ),
                                              Text(
                                                [
                                                  d.isLend ? 'Cho vay' : 'Đi vay',
                                                  if (dueStr != null)
                                                    'Hạn: $dueStr',
                                                  if (d.note.isNotEmpty) d.note,
                                                ].join(' • '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (d.isSettled
                                                    ? colors.income
                                                    : accent)
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            d.isSettled
                                                ? 'Đã tất toán'
                                                : CurrencyFormatter.formatVnd(
                                                    d.remainingAmount,
                                                    hidden: hideBalance,
                                                  ),
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: d.isSettled
                                                  ? colors.income
                                                  : accent,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures:
                                                  AppTypography.tabularFeatures,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (!d.isSettled) ...[
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          minHeight: 7,
                                          value: d.progress,
                                          backgroundColor:
                                              accent.withValues(alpha: 0.14),
                                          valueColor:
                                              AlwaysStoppedAnimation(accent),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Đã trả: ${CurrencyFormatter.formatVnd(d.paidAmount, hidden: hideBalance)} / ${CurrencyFormatter.formatVnd(d.amount, hidden: hideBalance)}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontFeatures: AppTypography
                                                    .tabularFeatures,
                                              ),
                                            ),
                                          ),
                                          FilledButton.tonal(
                                            onPressed: () =>
                                                _openPaymentDialog(context, d),
                                            child: Text(
                                              d.isLend
                                                  ? 'Thu nợ'
                                                  : 'Trả nợ',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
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

  Future<void> _openDebtEditor(BuildContext context, {DebtModel? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DebtEditorSheet(existing: existing),
    );
  }

  Future<void> _openPaymentDialog(BuildContext context, DebtModel debt) async {
    final wallets = ref.read(activeWalletsProvider);
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cần có ít nhất 1 ví để ghi nhận thanh toán')),
      );
      return;
    }

    final amountCtrl = TextEditingController(
      text: debt.remainingAmount.toString(),
    );
    var selectedWalletId = wallets.first.id;
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(debt.isLend ? 'Thu nợ từ ${debt.personName}' : 'Trả nợ cho ${debt.personName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền thanh toán (VND)',
                  suffixText: '₫',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedWalletId,
                decoration: const InputDecoration(labelText: 'Ví giao dịch'),
                items: wallets
                    .map((w) => DropdownMenuItem(value: w.id, child: Text(w.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedWalletId = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final pay = int.tryParse(
                            amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                          ) ??
                          0;
                      if (pay <= 0) return;
                      final uid = ref.read(currentUidProvider);
                      if (uid == null) return;
                      setDialogState(() => isSaving = true);
                      try {
                        final firstDay = ref
                                .read(userProfileProvider)
                                .value
                                ?.firstDayOfMonth ??
                            1;
                        final cats = ref.read(activeCategoriesProvider);
                        final defaultCatId = debt.isLend
                            ? cats
                                .where((c) => c.type == 'income')
                                .firstOrNull
                                ?.id
                            : cats
                                .where((c) => c.type == 'expense')
                                .firstOrNull
                                ?.id;
                        await ref.read(debtRepositoryProvider).recordPayment(
                              uid,
                              debt: debt,
                              payAmount: pay,
                              walletId: selectedWalletId,
                              categoryId: defaultCatId,
                              firstDayOfMonth: firstDay,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Lỗi thanh toán: $e')),
                          );
                        }
                      }
                    },
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );
    amountCtrl.dispose();
  }
}

class _DebtEditorSheet extends ConsumerStatefulWidget {
  const _DebtEditorSheet({this.existing});

  final DebtModel? existing;

  @override
  ConsumerState<_DebtEditorSheet> createState() => _DebtEditorSheetState();
}

class _DebtEditorSheetState extends ConsumerState<_DebtEditorSheet> {
  static const _uuid = Uuid();
  late TextEditingController _personCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _noteCtrl;
  late String _type;
  DateTime? _dueDate;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    _personCtrl = TextEditingController(text: d?.personName ?? '');
    _amountCtrl = TextEditingController(text: d != null ? d.amount.toString() : '');
    _noteCtrl = TextEditingController(text: d?.note ?? '');
    _type = d?.type ?? 'lend';
    _dueDate = d?.dueDate;
  }

  @override
  void dispose() {
    _personCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    final uid = ref.read(currentUidProvider);
    final person = _personCtrl.text.trim();
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (uid == null || person.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên đối tác và số tiền > 0')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(debtRepositoryProvider);
      if (_isEditing) {
        final old = widget.existing!;
        final settled = old.paidAmount >= amount;
        await repo.saveDebt(
          uid,
          old.copyWith(
            personName: person,
            type: _type,
            amount: amount,
            dueDate: _dueDate,
            clearDueDate: _dueDate == null,
            note: _noteCtrl.text.trim(),
            isSettled: settled,
          ),
        );
      } else {
        await repo.saveDebt(
          uid,
          DebtModel(
            id: _uuid.v4(),
            personName: person,
            type: _type,
            amount: amount,
            dueDate: _dueDate,
            note: _noteCtrl.text.trim(),
          ),
          isNew: true,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu khoản nợ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _isEditing ? 'Sửa khoản nợ' : 'Thêm khoản nợ mới',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      onPressed: () async {
                        final uid = ref.read(currentUidProvider);
                        if (uid != null) {
                          await ref
                              .read(debtRepositoryProvider)
                              .deleteDebt(uid, widget.existing!.id);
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
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'lend', label: Text('Cho vay')),
                    ButtonSegment(value: 'borrow', label: Text('Đi vay')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (v) => setState(() => _type = v.first),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _personCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên người / đối tác',
                  hintText: 'VD: Anh Minh, Bạn Lan',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền (VND)',
                  suffixText: '₫',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (tùy chọn)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDueDate,
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(
                        _dueDate == null
                            ? 'Chọn ngày đáo hạn (tùy chọn)'
                            : 'Hạn: ${_dueDate!.day.toString().padLeft(2, '0')}/${_dueDate!.month.toString().padLeft(2, '0')}/${_dueDate!.year}',
                      ),
                    ),
                  ),
                  if (_dueDate != null)
                    IconButton(
                      onPressed: () => setState(() => _dueDate = null),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(_isEditing ? 'Lưu thay đổi' : 'Tạo khoản nợ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
