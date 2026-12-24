import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/utils/math_evaluator.dart';

void main() {
  group('MathEvaluator', () {
    test('evaluates addition, subtraction, multiplication precedence', () {
      expect(MathEvaluator.evaluate('45000+20000'), 65000);
      expect(MathEvaluator.evaluate('20000+5000×3'), 35000);
      expect(MathEvaluator.evaluate('100000-25000÷5'), 95000);
    });

    test('handles trailing operator and divide by zero safely', () {
      expect(MathEvaluator.evaluate('50000+'), 50000);
      expect(MathEvaluator.evaluate('50000÷0'), isNull);
      expect(MathEvaluator.evaluate('1000-5000'), isNull); // <= 0 rejected
      expect(MathEvaluator.evaluate(''), isNull);
    });
  });

  group('CurrencyFormatter', () {
    test('formats VND and Privacy Mode accurately', () {
      expect(CurrencyFormatter.formatVnd(150000), '150.000 ₫');
      expect(CurrencyFormatter.formatVnd(150000, showPlusSign: true), '+150.000 ₫');
      expect(CurrencyFormatter.formatVnd(-50000), '-50.000 ₫');
      expect(CurrencyFormatter.formatVnd(150000, hidden: true), '•••••• ₫');
      expect(CurrencyFormatter.formatSignedByType(45000, 'expense'), '-45.000 ₫');
      expect(CurrencyFormatter.formatSignedByType(45000, 'income'), '+45.000 ₫');
      expect(CurrencyFormatter.formatCompact(1500000), '1,5 Tr');
    });
  });

  group('DateRangeHelper', () {
    test('computes billing cycle for default and custom payday', () {
      expect(
        DateRangeHelper.billingCycleFor(DateTime(2026, 12, 24)),
        '2026-12',
      );
      expect(
        DateRangeHelper.billingCycleFor(
          DateTime(2026, 11, 25),
          firstDayOfMonth: 25,
        ),
        '2026-12',
      );
      expect(
        DateRangeHelper.billingCycleFor(
          DateTime(2026, 12, 26),
          firstDayOfMonth: 25,
        ),
        '2027-01',
      );
    });

    test('shifts and builds recent year-months list', () {
      expect(DateRangeHelper.shiftYearMonth('2026-01', -1), '2025-12');
      expect(DateRangeHelper.recentYearMonths('2026-03', 3), [
        '2026-01',
        '2026-02',
        '2026-03',
      ]);
    });
  });
}
