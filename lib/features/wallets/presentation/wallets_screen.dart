import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/quick_add_sheet.dart';
import 'package:uuid/uuid.dart';

class WalletsScreen extends ConsumerWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final wallets = ref.watch(walletsProvider).value ?? const <WalletModel>[];
    final active = wallets.where((w) => !w.isArchived).toList();
    final archived = wallets.where((w) => w.isArchived).toList();
    final totalNetWorth = ref.watch(totalNetWorthProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ví & Tài khoản'),
        actions: [
          TextButton.icon(
            onPressed: active.length < 2
                ? null
                : () => showQuickAddSheet(context, initialType: 'transfer'),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('Chuyển ví'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openWalletEditor(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm ví'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // Total card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tổng tài sản khả dụng',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            AmountText(
                              amount: totalNetWorth,
                              hidden: hideBalance,
                              style: theme.textTheme.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${active.length} ví hoạt động',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Active wallets
              for (final w in active) ...[
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openWalletEditor(context, ref, existing: w),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CategoryIconBadge(
                                iconKey: w.iconKey,
                                colorHex: w.colorHex,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            w.name,
                                            style: theme.textTheme.titleSmall,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (!w.includeInTotal) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.subtleBorder,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'Không tính tổng',
                                              style: theme.textTheme.labelSmall,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      w.typeLabel,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              AmountText(
                                amount: w.currentBalance,
                                hidden: hideBalance,
                                color: w.currentBalance < 0
                                    ? colors.expense
                                    : null,
                                style: theme.textTheme.titleMedium,
                              ),
                            ],
                          ),
                          if (w.type == 'credit' && w.creditLimit != null) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Hạn mức: ${CurrencyFormatter.formatVnd(w.creditLimit!, hidden: hideBalance)}',
                                  style: theme.textTheme.labelSmall,
                                ),
                                Text(
                                  'Còn lại: ${CurrencyFormatter.formatVnd(w.remainingCreditLimit ?? 0, hidden: hideBalance)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.income,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              if (archived.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Ví đã lưu trữ (${archived.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final w in archived)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Opacity(
                          opacity: 0.5,
                          child: CategoryIconBadge(
                            iconKey: w.iconKey,
                            colorHex: w.colorHex,
                          ),
                        ),
                        title: Text(w.name),
                        subtitle: Text(
                          CurrencyFormatter.formatVnd(
                            w.currentBalance,
                            hidden: hideBalance,
                          ),
                        ),
                        trailing: TextButton(
                          onPressed: () {
                            final uid = ref.read(currentUidProvider);
                            if (uid != null) {
                              ref
                                  .read(walletRepositoryProvider)
                                  .setArchived(uid, w.id, false);
                            }
                          },
                          child: const Text('Khôi phục'),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openWalletEditor(
    BuildContext context,
    WidgetRef ref, {
    WalletModel? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _WalletEditorSheet(existing: existing),
    );
  }
}

class _WalletEditorSheet extends ConsumerStatefulWidget {
  const _WalletEditorSheet({this.existing});

  final WalletModel? existing;

  @override
  ConsumerState<_WalletEditorSheet> createState() => _WalletEditorSheetState();
}

class _WalletEditorSheetState extends ConsumerState<_WalletEditorSheet> {
  static const _uuid = Uuid();
  late TextEditingController _nameCtrl;
  late TextEditingController _balanceCtrl;
  late TextEditingController _creditLimitCtrl;
  late TextEditingController _statementDayCtrl;
  late TextEditingController _dueDayCtrl;
  late String _type;
  late String _iconKey;
  late String _colorHex;
  late bool _includeInTotal;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final w = widget.existing;
    _nameCtrl = TextEditingController(text: w?.name ?? '');
    _balanceCtrl = TextEditingController(
      text: (w?.initialBalance ?? 0).toString(),
    );
    _creditLimitCtrl = TextEditingController(
      text: w?.creditLimit?.toString() ?? '',
    );
    _statementDayCtrl = TextEditingController(
      text: w?.statementDay?.toString() ?? '',
    );
    _dueDayCtrl = TextEditingController(
      text: w?.dueDay?.toString() ?? '',
    );
    _type = w?.type ?? 'cash';
    _iconKey = w?.iconKey ?? 'wallet';
    _colorHex = w?.colorHex ?? '#1E40AF';
    _includeInTotal = w?.includeInTotal ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _creditLimitCtrl.dispose();
    _statementDayCtrl.dispose();
    _dueDayCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên ví')),
      );
      return;
    }

    final rawBal = _balanceCtrl.text.replaceAll(RegExp(r'[^0-9-]'), '');
    final initialBal = rawBal.isEmpty ? 0 : int.tryParse(rawBal);
    if (initialBal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Số dư ban đầu không hợp lệ')),
      );
      return;
    }

    final creditLim = _type == 'credit'
        ? int.tryParse(_creditLimitCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''))
        : null;
    final statementDay = _type == 'credit'
        ? int.tryParse(_statementDayCtrl.text.trim())?.clamp(1, 28)
        : null;
    final dueDay = _type == 'credit'
        ? int.tryParse(_dueDayCtrl.text.trim())?.clamp(1, 28)
        : null;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(walletRepositoryProvider);
      if (_isEditing) {
        final old = widget.existing!;
        final balanceDiff = initialBal - old.initialBalance;
        final updated = old.copyWith(
          name: name,
          type: _type,
          initialBalance: initialBal,
          currentBalance: old.currentBalance + balanceDiff,
          iconKey: _iconKey,
          colorHex: _colorHex,
          includeInTotal: _includeInTotal,
          creditLimit: creditLim,
          clearCreditLimit: _type != 'credit',
          statementDay: statementDay,
          dueDay: dueDay,
        );
        await repo.updateWallet(uid, updated);
      } else {
        final existingCount =
            ref.read(walletsProvider).value?.length ?? 0;
        final created = WalletModel(
          id: _uuid.v4(),
          name: name,
          type: _type,
          initialBalance: initialBal,
          currentBalance: initialBal,
          iconKey: _iconKey,
          colorHex: _colorHex,
          includeInTotal: _includeInTotal,
          sortOrder: existingCount,
          creditLimit: creditLim,
          statementDay: statementDay,
          dueDay: dueDay,
        );
        await repo.createWallet(uid, created);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu ví: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    const walletIcons = [
      'money',
      'bank',
      'wallet',
      'credit_card',
      'piggy_bank',
      'coins',
    ];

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
                  _isEditing ? 'Chỉnh sửa ví' : 'Tạo ví mới',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                if (_isEditing)
                  TextButton.icon(
                    onPressed: () async {
                      final uid = ref.read(currentUidProvider);
                      if (uid != null) {
                        await ref
                            .read(walletRepositoryProvider)
                            .setArchived(uid, widget.existing!.id, true);
                        if (context.mounted) Navigator.pop(context);
                      }
                    },
                    icon: Icon(
                      Icons.archive_outlined,
                      size: 18,
                      color: colors.expense,
                    ),
                    label: Text(
                      'Lưu trữ',
                      style: TextStyle(color: colors.expense),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên ví',
                hintText: 'VD: Vietcombank, MoMo, Tiền mặt',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Loại ví'),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Tiền mặt')),
                DropdownMenuItem(value: 'bank', child: Text('Ngân hàng')),
                DropdownMenuItem(value: 'ewallet', child: Text('Ví điện tử')),
                DropdownMenuItem(value: 'credit', child: Text('Thẻ tín dụng')),
                DropdownMenuItem(value: 'saving', child: Text('Tiết kiệm')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _type = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _balanceCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'Số dư ban đầu (VND)',
                suffixText: '₫',
              ),
            ),
            if (_type == 'credit') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _creditLimitCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Hạn mức tín dụng (VND)',
                  suffixText: '₫',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _statementDayCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Ngày sao kê (1–28)',
                        hintText: 'VD: 25',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _dueDayCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Hạn thanh toán (1–28)',
                        hintText: 'VD: 15',
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Cộng vào Tổng tài sản'),
              value: _includeInTotal,
              onChanged: (v) => setState(() => _includeInTotal = v),
            ),
            const SizedBox(height: 8),
            Text('Biểu tượng', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: walletIcons
                  .map(
                    (k) => InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _iconKey = k),
                      child: CategoryIconBadge(
                        iconKey: k,
                        colorHex: _colorHex,
                        isSelected: _iconKey == k,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            Text('Màu sắc', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: IconRegistry.colorPaletteHex
                  .map(
                    (hex) => InkWell(
                      onTap: () => setState(() => _colorHex = hex),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: IconRegistry.parseColor(hex),
                          shape: BoxShape.circle,
                          border: _colorHex == hex
                              ? Border.all(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(_isEditing ? 'Lưu thay đổi' : 'Tạo ví'),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
