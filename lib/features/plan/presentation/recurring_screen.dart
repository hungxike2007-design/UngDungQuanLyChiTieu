import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/core/models/recurring_rule_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:uuid/uuid.dart';

class RecurringScreen extends ConsumerStatefulWidget {
  const RecurringScreen({super.key});

  @override
  ConsumerState<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends ConsumerState<RecurringScreen> {
  String? _recordingRuleId;

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(recurringRulesProvider).value ??
        const <RecurringRuleModel>[];
    final walletsMap = ref.watch(walletsMapProvider);
    final categoriesMap = ref.watch(categoriesMapProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final colors = context.appColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Giao dịch định kỳ')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRuleSheet(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm định kỳ'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: rules.isEmpty
              ? EmptyStateView(
                  icon: Icons.repeat_rounded,
                  title: 'Chưa có giao dịch định kỳ',
                  subtitle:
                      'Lưu sẵn tiền nhà, điện nước, Netflix hay lương tháng để ghi nhận chỉ với 1 chạm.',
                  actionLabel: 'Tạo quy tắc định kỳ',
                  onAction: () => _openRuleSheet(context, ref),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: rules.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final r = rules[i];
                    final cat = categoriesMap[r.categoryId];
                    final wallet = walletsMap[r.walletId];
                    final nextDate =
                        '${r.nextRunDate.day.toString().padLeft(2, '0')}/${r.nextRunDate.month.toString().padLeft(2, '0')}/${r.nextRunDate.year}';

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                CategoryIconBadge(
                                  iconKey: cat?.iconKey ?? 'repeat',
                                  colorHex: cat?.colorHex ?? '#1E40AF',
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.note.isNotEmpty
                                            ? r.note
                                            : (cat?.name ?? 'Định kỳ'),
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${r.frequencyLabel} • ${wallet?.name ?? 'Ví'} • Kỳ tới: $nextDate',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                AmountText(
                                  amount: r.amount,
                                  type: r.type,
                                  hidden: hideBalance,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () {
                                    final uid = ref.read(currentUidProvider);
                                    if (uid != null) {
                                      ref
                                          .read(planRepositoryProvider)
                                          .deleteRecurringRule(uid, r.id);
                                    }
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: colors.expense,
                                  ),
                                  label: Text(
                                    'Xóa',
                                    style: TextStyle(color: colors.expense),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.tonalIcon(
                                  onPressed: _recordingRuleId != null
                                      ? null
                                      : () async {
                                          final uid =
                                              ref.read(currentUidProvider);
                                          final firstDay = ref
                                                  .read(userProfileProvider)
                                                  .value
                                                  ?.firstDayOfMonth ??
                                              1;
                                          if (uid == null) return;
                                          setState(
                                            () => _recordingRuleId = r.id,
                                          );
                                          try {
                                            await ref
                                                .read(planRepositoryProvider)
                                                .recordNow(
                                                  uid,
                                                  r,
                                                  firstDayOfMonth: firstDay,
                                                );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Đã ghi nhận giao dịch & cập nhật kỳ tiếp theo!',
                                                  ),
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Không thể ghi giao dịch: $e',
                                                  ),
                                                ),
                                              );
                                            }
                                          } finally {
                                            if (mounted) {
                                              setState(
                                                () => _recordingRuleId = null,
                                              );
                                            }
                                          }
                                        },
                                  icon: _recordingRuleId == r.id
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.check_circle_outline_rounded,
                                          size: 16,
                                        ),
                                  label: const Text('Ghi ngay'),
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
      ),
    );
  }

  Future<void> _openRuleSheet(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _RecurringRuleEditorSheet(),
    );
  }
}

class _RecurringRuleEditorSheet extends ConsumerStatefulWidget {
  const _RecurringRuleEditorSheet();

  @override
  ConsumerState<_RecurringRuleEditorSheet> createState() =>
      _RecurringRuleEditorSheetState();
}

class _RecurringRuleEditorSheetState
    extends ConsumerState<_RecurringRuleEditorSheet> {
  static const _uuid = Uuid();
  final _noteCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String _type = 'expense';
  String _frequency = 'monthly';
  String? _walletId;
  String? _categoryId;
  bool _isSaving = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final uid = ref.read(currentUidProvider);
    final wallets = ref.read(activeWalletsProvider);
    final cats = ref
        .read(activeCategoriesProvider)
        .where((c) => c.type == _type)
        .toList();
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    final wId = _walletId ?? wallets.firstOrNull?.id;
    final cId = _categoryId ?? cats.firstOrNull?.id;
    if (uid == null || amount <= 0 || wId == null || cId == null) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(planRepositoryProvider).saveRecurringRule(
            uid,
            RecurringRuleModel(
              id: _uuid.v4(),
              walletId: wId,
              categoryId: cId,
              type: _type,
              amount: amount,
              note: _noteCtrl.text.trim(),
              frequency: _frequency,
              nextRunDate: DateTime.now(),
            ),
            isNew: true,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu quy tắc định kỳ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(activeWalletsProvider);
    final cats = ref
        .watch(activeCategoriesProvider)
        .where((c) => c.type == _type)
        .toList();

    final effectiveWalletId = wallets.any((w) => w.id == _walletId)
        ? _walletId
        : wallets.firstOrNull?.id;
    final effectiveCatId = cats.any((c) => c.id == _categoryId)
        ? _categoryId
        : cats.firstOrNull?.id;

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
            Text(
              'Tạo giao dịch định kỳ',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Chi tiêu')),
                  ButtonSegment(value: 'income', label: Text('Thu nhập')),
                ],
                selected: {_type},
                onSelectionChanged: (v) => setState(() {
                  _type = v.first;
                  _categoryId = null;
                }),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên khoản định kỳ',
                hintText: 'VD: Tiền thuê nhà, Gói Netflix, Lương tháng',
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
            DropdownButtonFormField<String>(
              initialValue: _frequency,
              decoration: const InputDecoration(labelText: 'Tần suất'),
              items: const [
                DropdownMenuItem(value: 'daily', child: Text('Hằng ngày')),
                DropdownMenuItem(value: 'weekly', child: Text('Hằng tuần')),
                DropdownMenuItem(value: 'monthly', child: Text('Hằng tháng')),
                DropdownMenuItem(value: 'yearly', child: Text('Hằng năm')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _frequency = v);
              },
            ),
            const SizedBox(height: 10),
            if (wallets.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: effectiveWalletId,
                decoration: const InputDecoration(labelText: 'Ví áp dụng'),
                items: wallets
                    .map((w) => DropdownMenuItem(value: w.id, child: Text(w.name)))
                    .toList(),
                onChanged: (v) => setState(() => _walletId = v),
              ),
            const SizedBox(height: 10),
            if (cats.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: effectiveCatId,
                decoration: const InputDecoration(labelText: 'Danh mục'),
                items: cats
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : _save,
                child: const Text('Lưu quy tắc định kỳ'),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
