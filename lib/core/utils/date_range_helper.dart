/// Tiện ích xử lý chu kỳ lương (`firstDayOfMonth`) và hiển thị ngày tiếng Việt.
abstract final class DateRangeHelper {
  /// Tính khóa `YYYY-MM` của một ngày dựa trên ngày bắt đầu chu kỳ (`1`..`28`).
  /// Ví dụ `firstDayOfMonth = 25`: ngày 25/11/2026 thuộc chu kỳ `2026-12`.
  static String billingCycleFor(DateTime date, {int firstDayOfMonth = 1}) {
    final safeStart = firstDayOfMonth.clamp(1, 28);
    var year = date.year;
    var month = date.month;
    if (safeStart > 1 && date.day >= safeStart) {
      month += 1;
      if (month > 12) {
        month = 1;
        year += 1;
      }
    }
    return '$year-${month.toString().padLeft(2, '0')}';
  }

  static String shiftYearMonth(String yearMonth, int deltaMonths) {
    final parts = yearMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final shifted = DateTime(year, month + deltaMonths, 1);
    return '${shifted.year}-${shifted.month.toString().padLeft(2, '0')}';
  }

  static List<String> recentYearMonths(String anchorYearMonth, int count) {
    final result = <String>[];
    for (var i = count - 1; i >= 0; i--) {
      result.add(shiftYearMonth(anchorYearMonth, -i));
    }
    return result;
  }

  static String formatYearMonthLabel(String yearMonth) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return yearMonth;
    final year = int.tryParse(parts[0]) ?? 2026;
    final month = int.tryParse(parts[1]) ?? 1;
    return 'Tháng $month, $year';
  }

  static String formatShortMonth(String yearMonth) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return yearMonth;
    final month = int.tryParse(parts[1]) ?? 1;
    return 'T$month';
  }

  static String formatDayHeader(DateTime date, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    final dm =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

    if (diff == 0) return 'Hôm nay • $dm';
    if (diff == 1) return 'Hôm qua • $dm';
    const weekdays = [
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
      'Chủ Nhật',
    ];
    final weekday = weekdays[date.weekday - 1];
    return '$weekday • $dm/${date.year}';
  }

  static String formatDateTimeShort(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final h = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$d/$m/${date.year} • $h:$min';
  }
}
