import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.tx,
    required this.walletsMap,
    required this.categoriesMap,
    this.hideBalance = false,
    this.onTap,
    this.onLongPress,
  });

  final TransactionModel tx;
  final Map<String, WalletModel> walletsMap;
  final Map<String, CategoryModel> categoriesMap;
  final bool hideBalance;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final wallet = walletsMap[tx.walletId];
    final toWallet = tx.toWalletId != null ? walletsMap[tx.toWalletId] : null;
    final category = tx.categoryId != null ? categoriesMap[tx.categoryId] : null;

    final title = tx.isTransfer
        ? 'Chuyển khoản'
        : (category?.name ?? 'Chưa phân loại');

    final walletLabel = tx.isTransfer
        ? '${wallet?.name ?? 'Ví nguồn'} → ${toWallet?.name ?? 'Ví đích'}'
        : (wallet?.name ?? 'Ví');

    final subtitleParts = <String>[
      walletLabel,
      if (tx.note.trim().isNotEmpty) tx.note.trim(),
    ];

    final timeStr =
        '${tx.transactionDate.hour.toString().padLeft(2, '0')}:${tx.transactionDate.minute.toString().padLeft(2, '0')}';

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            if (tx.isTransfer)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.transfer.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.swap_horiz_rounded,
                  color: colors.transfer,
                  size: 22,
                ),
              )
            else
              CategoryIconBadge(
                iconKey: category?.iconKey ?? 'dots_three_circle',
                colorHex: category?.colorHex ?? '#64748B',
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
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      if (tx.hasPendingWrites) ...[
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Đang chờ đồng bộ lên Firebase',
                          child: Icon(
                            Icons.cloud_upload_outlined,
                            size: 14,
                            color: colors.warning,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (tx.tags.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 2,
                      children: tx.tags
                          .take(3)
                          .map(
                            (tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '#$tag',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AmountText(
                  amount: tx.amount,
                  type: tx.type,
                  hidden: hideBalance,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(timeStr, style: theme.textTheme.labelSmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
