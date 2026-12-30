import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:quanlychitieu_app/features/shared_wallets/domain/shared_wallet_model.dart';
import 'package:quanlychitieu_app/features/shared_wallets/domain/shared_wallet_settlement_calculator.dart';
import 'package:uuid/uuid.dart';

class SharedWalletDetailScreen extends ConsumerWidget {
  const SharedWalletDetailScreen({super.key, required this.walletId});

  final String walletId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(sharedWalletDetailProvider(walletId));
    final txsAsync = ref.watch(sharedWalletTransactionsProvider(walletId));
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final uid = ref.watch(currentUidProvider);
    final colors = context.appColors;
    final theme = Theme.of(context);

    return walletAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Ví chung')),
        body: ErrorStateView(message: e.toString()),
      ),
      data: (wallet) {
        if (wallet == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Ví chung')),
            body: const EmptyStateView(
              icon: Icons.groups_outlined,
              title: 'Không tìm thấy ví chung',
              subtitle: 'Ví này không tồn tại hoặc bạn không còn là thành viên.',
            ),
          );
        }

        final members = wallet.members.values.toList()
          ..sort((a, b) => b.totalContributed.compareTo(a.totalContributed));
        final settlements =
            SharedWalletSettlementCalculator.computeEqualContributionSettlements(
          members,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(wallet.name),
            actions: [
              IconButton(
                tooltip: 'Sao chép mã mời',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: wallet.inviteCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Đã sao chép mã mời: ${wallet.inviteCode}',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.share_outlined),
              ),
              if (uid != null && uid != wallet.ownerUid)
                IconButton(
                  tooltip: 'Rời ví chung',
                  onPressed: () async {
                    await ref
                        .read(sharedWalletRepositoryProvider)
                        .leaveSharedWallet(walletId: wallet.id, uid: uid);
                    if (context.mounted) Navigator.pop(context);
                  },
                  icon: Icon(Icons.exit_to_app_rounded, color: colors.expense),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddSharedTxSheet(context, wallet),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Ghi thu / chi chung'),
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                  children: [
                    // Hero Balance + Invite Code
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            colors.heroGradientStart,
                            colors.heroGradientEnd,
                          ],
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
                                'Số dư quỹ chung',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                              const Spacer(),
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(
                                    ClipboardData(text: wallet.inviteCode),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Đã sao chép mã mời: ${wallet.inviteCode}',
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.key_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Mã: ${wallet.inviteCode}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          AmountText(
                            amount: wallet.currentBalance,
                            hidden: hideBalance,
                            color: Colors.white,
                            style: theme.textTheme.headlineLarge?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Tổng đóng: ${CurrencyFormatter.formatVnd(wallet.totalContributed, hidden: hideBalance)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFF6EE7B7),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Tổng chi: ${CurrencyFormatter.formatVnd(wallet.totalSpent, hidden: hideBalance)}',
                                  textAlign: TextAlign.right,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: const Color(0xFFFCA5A5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Members leaderboard
                    Text(
                      'Thành viên (${members.length})',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < members.length; i++) ...[
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor: theme.colorScheme.primary
                                    .withValues(alpha: 0.14),
                                child: Text(
                                  members[i].displayName.isNotEmpty
                                      ? members[i].displayName[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              title: Text(
                                members[i].displayName +
                                    (members[i].role == 'owner'
                                        ? ' (Trưởng nhóm)'
                                        : ''),
                              ),
                              subtitle: Text(
                                'Đã đóng: ${CurrencyFormatter.formatVnd(members[i].totalContributed, hidden: hideBalance)} • Đã chi: ${CurrencyFormatter.formatVnd(members[i].totalSpent, hidden: hideBalance)}',
                              ),
                            ),
                            if (i < members.length - 1)
                              const Divider(indent: 68),
                          ],
                        ],
                      ),
                    ),

                    // Equal Settlement suggestions
                    if (settlements.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Gợi ý chia đều đóng góp',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: Column(
                          children: [
                            for (var i = 0; i < settlements.length; i++) ...[
                              ListTile(
                                leading: Icon(
                                  Icons.swap_horiz_rounded,
                                  color: colors.transfer,
                                ),
                                title: Text(
                                  '${settlements[i].fromName} → ${settlements[i].toName}',
                                ),
                                trailing: AmountText(
                                  amount: settlements[i].amount,
                                  hidden: hideBalance,
                                  color: colors.transfer,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (i < settlements.length - 1)
                                const Divider(indent: 56),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // Realtime Transactions feed
                    const SizedBox(height: 18),
                    Text(
                      'Lịch sử quỹ chung',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    txsAsync.when(
                      loading: () => const LoadingSkeletonList(itemCount: 3),
                      error: (e, _) => ErrorStateView(message: e.toString()),
                      data: (txs) {
                        if (txs.isEmpty) {
                          return Card(
                            child: EmptyStateView(
                              icon: Icons.receipt_long_outlined,
                              title: 'Chưa có giao dịch chung nào',
                              subtitle:
                                  'Bấm nút bên dưới để đóng góp vào quỹ hoặc ghi khoản chi tiêu chung.',
                              actionLabel: 'Ghi khoản đầu tiên',
                              onAction: () =>
                                  _openAddSharedTxSheet(context, wallet),
                            ),
                          );
                        }

                        return Card(
                          child: Column(
                            children: [
                              for (var i = 0; i < txs.length; i++) ...[
                                ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: (txs[i].isContribute
                                            ? colors.income
                                            : colors.expense)
                                        .withValues(alpha: 0.14),
                                    child: Icon(
                                      txs[i].isContribute
                                          ? Icons.south_west_rounded
                                          : Icons.north_east_rounded,
                                      color: txs[i].isContribute
                                          ? colors.income
                                          : colors.expense,
                                      size: 18,
                                    ),
                                  ),
                                  title: Text(
                                    txs[i].note.isNotEmpty
                                        ? txs[i].note
                                        : (txs[i].isContribute
                                            ? 'Đóng góp vào quỹ'
                                            : txs[i].categoryLabel),
                                  ),
                                  subtitle: Text(
                                    '${txs[i].createdByName} • ${DateRangeHelper.formatDateTimeShort(txs[i].transactionDate)}',
                                  ),
                                  trailing: AmountText(
                                    amount: txs[i].amount,
                                    type: txs[i].isContribute
                                        ? 'income'
                                        : 'expense',
                                    hidden: hideBalance,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onLongPress: () async {
                                    await ref
                                        .read(sharedWalletRepositoryProvider)
                                        .deleteSharedTransaction(
                                          walletId: wallet.id,
                                          tx: txs[i],
                                        );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content:
                                              Text('Đã xóa giao dịch chung'),
                                        ),
                                      );
                                    }
                                  },
                                ),
                                if (i < txs.length - 1)
                                  const Divider(indent: 68),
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
      },
    );
  }

  Future<void> _openAddSharedTxSheet(
    BuildContext context,
    SharedWalletModel wallet,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddSharedTxSheet(wallet: wallet),
    );
  }
}

class _AddSharedTxSheet extends ConsumerStatefulWidget {
  const _AddSharedTxSheet({required this.wallet});

  final SharedWalletModel wallet;

  @override
  ConsumerState<_AddSharedTxSheet> createState() => _AddSharedTxSheetState();
}

class _AddSharedTxSheetState extends ConsumerState<_AddSharedTxSheet> {
  static const _uuid = Uuid();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _type = 'expense';
  bool _isSaving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final uid = ref.read(currentUidProvider);
    final user = ref.read(authStateProvider).value;
    final profile = ref.read(userProfileProvider).value;
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    if (uid == null) return;
    if (amount <= 0) {
      setState(() => _errorMsg = 'Vui lòng nhập số tiền lớn hơn 0.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });

    try {
      final tx = SharedTransactionModel(
        id: _uuid.v4(),
        type: _type,
        amount: amount,
        categoryLabel: _type == 'contribute' ? 'Đóng quỹ' : 'Chi chung',
        note: _noteCtrl.text.trim(),
        createdByUid: uid,
        createdByName: profile?.displayName ??
            user?.displayName ??
            user?.email?.split('@').first ??
            'Thành viên',
        transactionDate: DateTime.now(),
      );

      await ref
          .read(sharedWalletRepositoryProvider)
          .addSharedTransaction(walletId: widget.wallet.id, tx: tx);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMsg = 'Không thể lưu giao dịch chung: $e';
        });
      }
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
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ghi vào "${widget.wallet.name}"',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (_errorMsg != null) ...[
                Text(
                  _errorMsg!,
                  style: TextStyle(color: colors.expense, fontSize: 12),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('Chi chung')),
                    ButtonSegment(value: 'contribute', label: Text('Đóng quỹ')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (v) => setState(() => _type = v.first),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Số tiền (VND)',
                  suffixText: '₫',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  labelText: 'Ghi chú',
                  hintText: _type == 'contribute'
                      ? 'VD: Đóng quỹ tháng 12'
                      : 'VD: Đi siêu thị, Tiền điện nước',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: Text(
                    _isSaving
                        ? 'Đang lưu...'
                        : (_type == 'contribute'
                            ? 'Đóng vào quỹ'
                            : 'Lưu khoản chi'),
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
