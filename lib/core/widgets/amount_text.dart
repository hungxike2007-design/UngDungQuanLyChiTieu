import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';

/// Hiển thị số tiền chuẩn tabular figures (`tnum`), hỗ trợ Privacy Mode & màu ngữ nghĩa.
class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amount,
    this.type,
    this.style,
    this.hidden = false,
    this.showPlusSign = false,
    this.color,
    this.textAlign,
  });

  final int amount;

  /// Optional: `'income'`, `'expense'`, `'transfer'`.
  final String? type;
  final TextStyle? style;
  final bool hidden;
  final bool showPlusSign;
  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final resolvedColor = color ??
        switch (type) {
          'income' => appColors.income,
          'expense' => appColors.expense,
          'transfer' => appColors.transfer,
          _ => Theme.of(context).colorScheme.onSurface,
        };

    final formatted = type != null
        ? CurrencyFormatter.formatSignedByType(amount, type!, hidden: hidden)
        : CurrencyFormatter.formatVnd(
            amount,
            showPlusSign: showPlusSign,
            hidden: hidden,
          );

    final baseStyle = style ?? Theme.of(context).textTheme.titleSmall;
    return Text(
      formatted,
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (baseStyle ?? const TextStyle()).copyWith(
        color: resolvedColor,
        fontFeatures: AppTypography.tabularFeatures,
      ),
    );
  }
}
