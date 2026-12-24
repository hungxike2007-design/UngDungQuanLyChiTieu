import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';

/// Bàn phím máy tính nhanh 4x5 cho Quick Add (< 5 giây/giao dịch).
class CustomNumpad extends StatelessWidget {
  const CustomNumpad({
    super.key,
    required this.onKeyTap,
    required this.onBackspace,
    required this.onClear,
    required this.onEvaluate,
    required this.onSubmit,
    required this.hasOperator,
    required this.submitColor,
    this.isSaving = false,
    this.submitLabel = 'Lưu',
  });

  final ValueChanged<String> onKeyTap;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onEvaluate;
  final VoidCallback onSubmit;
  final bool hasOperator;
  final Color submitColor;
  final bool isSaving;
  final String submitLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keyBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final opBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

    Widget buildKey(
      String label, {
      VoidCallback? onTap,
      Color? bg,
      Color? fg,
      Widget? child,
      int flex = 1,
    }) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Material(
            color: bg ?? keyBg,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.selectionClick();
                if (onTap != null) {
                  onTap();
                } else {
                  onKeyTap(label);
                }
              },
              child: Container(
                height: 48,
                alignment: Alignment.center,
                child: child ??
                    Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: fg ?? Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        border: Border(top: BorderSide(color: colors.subtleBorder)),
      ),
      child: SafeArea(
        top: false,
        maintainBottomViewPadding: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Row(
            children: [
              buildKey('AC', onTap: onClear, bg: opBg, fg: colors.expense),
              buildKey('÷', bg: opBg),
              buildKey('×', bg: opBg),
              buildKey(
                '⌫',
                onTap: onBackspace,
                bg: opBg,
                child: Icon(
                  Icons.backspace_outlined,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          Row(
            children: [
              buildKey('7'),
              buildKey('8'),
              buildKey('9'),
              buildKey('-', bg: opBg),
            ],
          ),
          Row(
            children: [
              buildKey('4'),
              buildKey('5'),
              buildKey('6'),
              buildKey('+', bg: opBg),
            ],
          ),
          Row(
            children: [
              buildKey('1'),
              buildKey('2'),
              buildKey('3'),
              buildKey(
                '=',
                onTap: onEvaluate,
                bg: hasOperator
                    ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16)
                    : opBg,
                fg: hasOperator ? Theme.of(context).colorScheme.primary : null,
              ),
            ],
          ),
          Row(
            children: [
              buildKey('000'),
              buildKey('0'),
              buildKey(
                submitLabel,
                flex: 2,
                onTap: isSaving ? null : onSubmit,
                bg: submitColor,
                fg: Colors.white,
                child: isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            submitLabel,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(color: Colors.white),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }
}
