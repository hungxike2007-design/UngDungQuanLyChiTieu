import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';

class SharedWalletsScreen extends ConsumerWidget {
  const SharedWalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(sharedWalletsProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final colors = context.appColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ví chung Gia đình & Nhóm'),
        actions: [
          TextButton.icon(
            onPressed: () => _openJoinDialog(context),
            icon: const Icon(Icons.group_add_outlined, size: 18),
            label: const Text('Nhập mã'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tạo ví chung'),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: walletsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: LoadingSkeletonList(itemCount: 3),
              ),
              error: (e, _) => ErrorStateView(message: e.toString()),
              data: (wallets) {
                if (wallets.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.groups_rounded,
                    title: 'Chưa có ví chung nào',
                    subtitle:
                        'Tạo quỹ gia đình, quỹ phòng trọ hoặc quỹ du lịch để mọi người cùng ghi chép realtime và chia tiền công bằng.',
                    actionLabel: 'Tạo ví chung đầu tiên',
                    onAction: () => _openCreateSheet(context),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
                  itemCount: wallets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final w = wallets[i];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => context.push('/shared-wallets/${w.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          w.name,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        Text(
                                          '${w.memberUids.length} thành viên • Mã mời: ${w.inviteCode}',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded),
                                ],
                              ),
                              if (w.description.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  w.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MetricMini(
                                      label: 'Số dư quỹ',
                                      amount: w.currentBalance,
                                      hidden: hideBalance,
                                    ),
                                  ),
                                  Expanded(
                                    child: _MetricMini(
                                      label: 'Đã đóng',
                                      amount: w.totalContributed,
                                      type: 'income',
                                      hidden: hideBalance,
                                    ),
                                  ),
                                  Expanded(
                                    child: _MetricMini(
                                      label: 'Đã chi',
                                      amount: w.totalSpent,
                                      type: 'expense',
                                      hidden: hideBalance,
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
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCreateSheet(BuildContext context) async {
    final createdId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _CreateSharedWalletSheet(),
    );
    if (createdId != null && context.mounted) {
      context.push('/shared-wallets/$createdId');
    }
  }

  Future<void> _openJoinDialog(BuildContext context) async {
    final joinedId = await showDialog<String>(
      context: context,
      builder: (_) => const _JoinSharedWalletDialog(),
    );
    if (joinedId != null && context.mounted) {
      context.push('/shared-wallets/$joinedId');
    }
  }
}

class _CreateSharedWalletSheet extends ConsumerStatefulWidget {
  const _CreateSharedWalletSheet();

  @override
  ConsumerState<_CreateSharedWalletSheet> createState() =>
      _CreateSharedWalletSheetState();
}

class _CreateSharedWalletSheetState
    extends ConsumerState<_CreateSharedWalletSheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _selectedColor = '#1E40AF';
  bool _isSaving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final uid = ref.read(currentUidProvider);
    final user = ref.read(authStateProvider).value;
    final profile = ref.read(userProfileProvider).value;
    final name = _nameCtrl.text.trim();
    if (uid == null) return;
    if (name.isEmpty) {
      setState(() => _errorMsg = 'Vui lòng nhập tên ví chung.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });

    try {
      final id = await ref
          .read(sharedWalletRepositoryProvider)
          .createSharedWallet(
            ownerUid: uid,
            ownerName: profile?.displayName ??
                user?.displayName ??
                user?.email?.split('@').first ??
                'Trưởng nhóm',
            ownerEmail: user?.email,
            name: name,
            description: _descCtrl.text,
            colorHex: _selectedColor,
          );
      if (mounted) Navigator.pop(context, id);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMsg = 'Không thể tạo ví chung: $e';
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
                'Tạo ví chung mới',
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
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên quỹ / ví chung',
                  hintText: 'VD: Quỹ Gia Đình, Phòng Trọ 302, Team Đà Lạt',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Mô tả (tùy chọn)',
                  hintText: 'VD: Tiền ăn, điện nước chung hằng tháng',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Màu nhận diện',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: IconRegistry.colorPaletteHex
                    .take(8)
                    .map(
                      (hex) => InkWell(
                        onTap: () => setState(() => _selectedColor = hex),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: IconRegistry.parseColor(hex),
                            shape: BoxShape.circle,
                            border: _selectedColor == hex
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
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: Text(_isSaving ? 'Đang tạo...' : 'Tạo ví chung'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JoinSharedWalletDialog extends ConsumerStatefulWidget {
  const _JoinSharedWalletDialog();

  @override
  ConsumerState<_JoinSharedWalletDialog> createState() =>
      _JoinSharedWalletDialogState();
}

class _JoinSharedWalletDialogState
    extends ConsumerState<_JoinSharedWalletDialog> {
  final _codeCtrl = TextEditingController();
  bool _isJoining = false;
  String? _errorMsg;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final uid = ref.read(currentUidProvider);
    final user = ref.read(authStateProvider).value;
    final profile = ref.read(userProfileProvider).value;
    if (uid == null) return;
    if (_codeCtrl.text.trim().length < 4) {
      setState(() => _errorMsg = 'Vui lòng nhập mã mời 6 ký tự.');
      return;
    }

    setState(() {
      _isJoining = true;
      _errorMsg = null;
    });

    try {
      final joined = await ref
          .read(sharedWalletRepositoryProvider)
          .joinByInviteCode(
            inviteCode: _codeCtrl.text,
            uid: uid,
            displayName: profile?.displayName ??
                user?.displayName ??
                user?.email?.split('@').first ??
                'Thành viên',
            email: user?.email,
          );
      if (mounted) Navigator.pop(context, joined.id);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isJoining = false;
          _errorMsg = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: const Text('Tham gia ví chung'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Nhập mã mời 6 ký tự từ người tạo ví chung để cùng đồng bộ chi tiêu.',
          ),
          const SizedBox(height: 12),
          if (_errorMsg != null) ...[
            Text(
              _errorMsg!,
              style: TextStyle(color: colors.expense, fontSize: 12),
            ),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: _codeCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Mã mời 6 ký tự',
              hintText: 'VD: QCT8K2',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isJoining ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _isJoining ? null : _join,
          child: Text(_isJoining ? 'Đang tham gia...' : 'Tham gia'),
        ),
      ],
    );
  }
}

class _MetricMini extends StatelessWidget {
  const _MetricMini({
    required this.label,
    required this.amount,
    this.type,
    required this.hidden,
  });

  final String label;
  final int amount;
  final String? type;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        AmountText(
          amount: amount,
          type: type,
          hidden: hidden,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
        ),
      ],
    );
  }
}
