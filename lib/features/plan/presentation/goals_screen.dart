import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';
import 'package:quanlychitieu_app/core/models/savings_goal_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:uuid/uuid.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals =
        ref.watch(savingsGoalsProvider).value ?? const <SavingsGoalModel>[];
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final colors = context.appColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Mục tiêu tiết kiệm')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openGoalDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tạo mục tiêu'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: goals.isEmpty
              ? EmptyStateView(
                  icon: Icons.savings_outlined,
                  title: 'Chưa có mục tiêu tiết kiệm',
                  subtitle:
                      'Tạo quỹ dự phòng, du lịch hay mua sắm lớn và theo dõi tiến độ từng ngày.',
                  actionLabel: 'Tạo mục tiêu đầu tiên',
                  onAction: () => _openGoalDialog(context, ref),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: goals.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final g = goals[i];
                    final color = IconRegistry.parseColor(g.colorHex);
                    final pct = (g.progress * 100).round();
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CategoryIconBadge(
                                  iconKey: g.iconKey,
                                  colorHex: g.colorHex,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        g.name,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      Text(
                                        g.isCompleted
                                            ? 'Đã hoàn thành mục tiêu!'
                                            : 'Tiến độ: $pct%',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: g.isCompleted
                                              ? colors.income
                                              : colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Xóa mục tiêu',
                                  onPressed: () {
                                    final uid = ref.read(currentUidProvider);
                                    if (uid != null) {
                                      ref
                                          .read(planRepositoryProvider)
                                          .deleteGoal(uid, g.id);
                                    }
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: colors.expense,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                minHeight: 10,
                                value: g.progress,
                                backgroundColor: color.withValues(alpha: 0.14),
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${CurrencyFormatter.formatVnd(g.currentAmount, hidden: hideBalance)} / ${CurrencyFormatter.formatVnd(g.targetAmount, hidden: hideBalance)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontFeatures:
                                          AppTypography.tabularFeatures,
                                    ),
                                  ),
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _openContributeDialog(context, ref, g),
                                  icon: const Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Nạp thêm'),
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

  Future<void> _openContributeDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoalModel goal,
  ) async {
    final ctrl = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nạp vào "${goal.name}"'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Số tiền nạp thêm (VND)',
            suffixText: '₫',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(
                ctrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              Navigator.pop(ctx, val);
            },
            child: const Text('Nạp'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (amount != null && amount > 0) {
      final uid = ref.read(currentUidProvider);
      if (uid != null) {
        await ref
            .read(planRepositoryProvider)
            .addContribution(uid, goal, amount);
      }
    }
  }

  Future<void> _openGoalDialog(BuildContext context, WidgetRef ref) async {
    const uuid = Uuid();
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final initialCtrl = TextEditingController(text: '0');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tạo mục tiêu tiết kiệm'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên mục tiêu',
                hintText: 'VD: Quỹ dự phòng, Du lịch Đà Lạt',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số tiền mục tiêu (VND)',
                suffixText: '₫',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: initialCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Đã có sẵn (VND)',
                suffixText: '₫',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tạo'),
          ),
        ],
      ),
    );

    if (ok == true) {
      final uid = ref.read(currentUidProvider);
      final name = nameCtrl.text.trim();
      final target =
          int.tryParse(targetCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      final current =
          int.tryParse(initialCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      if (uid != null && name.isNotEmpty && target > 0) {
        await ref.read(planRepositoryProvider).saveGoal(
              uid,
              SavingsGoalModel(
                id: uuid.v4(),
                name: name,
                targetAmount: target,
                currentAmount: current,
                iconKey: 'piggy_bank',
                colorHex: '#059669',
              ),
              isNew: true,
            );
      }
    }

    nameCtrl.dispose();
    targetCtrl.dispose();
    initialCtrl.dispose();
  }
}
