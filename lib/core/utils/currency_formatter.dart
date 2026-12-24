import 'package:intl/intl.dart';

/// Định dạng tiền tệ VND chuẩn tiếng Việt, hỗ trợ ẩn số dư (Privacy Mode).
abstract final class CurrencyFormatter {
  static final NumberFormat _vndFormat = NumberFormat('#,##0', 'vi_VN');

  static String formatVnd(
    int amount, {
    bool showSymbol = true,
    bool showPlusSign = false,
    bool hidden = false,
  }) {
    if (hidden) return showSymbol ? '•••••• ₫' : '••••••';
    final absFormatted = _vndFormat.format(amount.abs());
    final sign = amount < 0
        ? '-'
        : (showPlusSign && amount > 0 ? '+' : '');
    return showSymbol ? '$sign$absFormatted ₫' : '$sign$absFormatted';
  }

  static String formatSignedByType(
    int amount,
    String type, {
    bool hidden = false,
  }) {
    if (hidden) return '•••••• ₫';
    final formatted = _vndFormat.format(amount.abs());
    return switch (type) {
      'income' => '+$formatted ₫',
      'expense' => '-$formatted ₫',
      _ => '$formatted ₫',
    };
  }

  static String formatCompact(int amount, {bool hidden = false}) {
    if (hidden) return '••••';
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000000) {
      final val = (abs / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
      return '$sign$val Tỷ';
    }
    if (abs >= 1000000) {
      final val = (abs / 1000000).toStringAsFixed(1).replaceAll('.', ',');
      return '$sign$val Tr';
    }
    if (abs >= 1000) {
      final val = (abs / 1000).toStringAsFixed(0);
      return '$sign${val}K';
    }
    return '$sign$abs ₫';
  }
}
