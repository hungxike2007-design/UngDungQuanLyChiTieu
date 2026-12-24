import 'package:material_ui/material_ui.dart';

/// Semantic color tokens cho cả Light Mode và Dark Mode (WCAG >= 4.5:1).
@immutable
class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  const AppColorsExtension({
    required this.income,
    required this.incomeSurface,
    required this.expense,
    required this.expenseSurface,
    required this.warning,
    required this.warningSurface,
    required this.transfer,
    required this.transferSurface,
    required this.cardBackground,
    required this.subtleBorder,
    required this.textSecondary,
    required this.heroGradientStart,
    required this.heroGradientEnd,
  });

  final Color income;
  final Color incomeSurface;
  final Color expense;
  final Color expenseSurface;
  final Color warning;
  final Color warningSurface;
  final Color transfer;
  final Color transferSurface;
  final Color cardBackground;
  final Color subtleBorder;
  final Color textSecondary;
  final Color heroGradientStart;
  final Color heroGradientEnd;

  static const light = AppColorsExtension(
    income: Color(0xFF059669),
    incomeSurface: Color(0xFFECFDF5),
    expense: Color(0xFFDC2626),
    expenseSurface: Color(0xFFFEF2F2),
    warning: Color(0xFFD97706),
    warningSurface: Color(0xFFFFFBEB),
    transfer: Color(0xFF0284C7),
    transferSurface: Color(0xFFF0F9FF),
    cardBackground: Color(0xFFFFFFFF),
    subtleBorder: Color(0xFFE2E8F0),
    textSecondary: Color(0xFF475569),
    heroGradientStart: Color(0xFF1E3A8A),
    heroGradientEnd: Color(0xFF1E40AF),
  );

  static const dark = AppColorsExtension(
    income: Color(0xFF10B981),
    incomeSurface: Color(0xFF064E3B),
    expense: Color(0xFFF87171),
    expenseSurface: Color(0xFF450A0A),
    warning: Color(0xFFFBBF24),
    warningSurface: Color(0xFF451A03),
    transfer: Color(0xFF38BDF8),
    transferSurface: Color(0xFF0C4A6E),
    cardBackground: Color(0xFF1E293B),
    subtleBorder: Color(0xFF334155),
    textSecondary: Color(0xFF94A3B8),
    heroGradientStart: Color(0xFF1E3A8A),
    heroGradientEnd: Color(0xFF2563EB),
  );

  @override
  AppColorsExtension copyWith({
    Color? income,
    Color? incomeSurface,
    Color? expense,
    Color? expenseSurface,
    Color? warning,
    Color? warningSurface,
    Color? transfer,
    Color? transferSurface,
    Color? cardBackground,
    Color? subtleBorder,
    Color? textSecondary,
    Color? heroGradientStart,
    Color? heroGradientEnd,
  }) {
    return AppColorsExtension(
      income: income ?? this.income,
      incomeSurface: incomeSurface ?? this.incomeSurface,
      expense: expense ?? this.expense,
      expenseSurface: expenseSurface ?? this.expenseSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      transfer: transfer ?? this.transfer,
      transferSurface: transferSurface ?? this.transferSurface,
      cardBackground: cardBackground ?? this.cardBackground,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      textSecondary: textSecondary ?? this.textSecondary,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
    );
  }

  @override
  AppColorsExtension lerp(ThemeExtension<AppColorsExtension>? other, double t) {
    if (other is! AppColorsExtension) return this;
    return AppColorsExtension(
      income: Color.lerp(income, other.income, t)!,
      incomeSurface: Color.lerp(incomeSurface, other.incomeSurface, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseSurface: Color.lerp(expenseSurface, other.expenseSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      transferSurface: Color.lerp(transferSurface, other.transferSurface, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      subtleBorder: Color.lerp(subtleBorder, other.subtleBorder, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      heroGradientStart: Color.lerp(
        heroGradientStart,
        other.heroGradientStart,
        t,
      )!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColorsExtension get appColors =>
      Theme.of(this).extension<AppColorsExtension>() ?? AppColorsExtension.light;
}
