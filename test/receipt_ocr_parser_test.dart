import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/features/transactions/domain/receipt_text_parser.dart';

void main() {
  group('ReceiptTextParser (#9 On-Device Vietnamese Receipt OCR)', () {
    test('extracts total, date, merchant, and coffee category from Highlands receipt', () {
      const sample = '''
HIGHLANDS COFFEE
123 Nguyen Hue, Q1, TP.HCM
Hotline: 1900 1755
Ngay: 30/12/2026 09:15
Phin Sua Da (L)       45.000
Banh Mi Que           19.000
TONG CONG:            64.000 VND
Tien khach dua:      100.000
Tien thoi:            36.000
''';
      final result = ReceiptTextParser.parse(sample);
      expect(result.amount, 64000);
      expect(result.date, DateTime(2026, 12, 30));
      expect(result.merchantName, 'HIGHLANDS COFFEE');
      expect(result.suggestedCategoryId, 'exp_coffee');
    });

    test('handles total amount on the next line and ignores customer cash/change', () {
      const sample = '''
WINMART PLUS
MST: 0104918404
Ngay 28-12-2026
Sua tuoi Vinamilk     38,000
Thit heo sach        112,000
TỔNG THANH TOÁN
150.000đ
Tiền khách đưa: 200.000đ
Tiền thối lại: 50.000đ
''';
      final result = ReceiptTextParser.parse(sample);
      expect(result.amount, 150000);
      expect(result.date, DateTime(2026, 12, 28));
      expect(result.suggestedCategoryId, 'exp_grocery');
    });

    test('parses shorthand k amounts and fallback largest plausible VND', () {
      const sample = '''
NHA THUOC LONG CHAU
2026-12-29
Thuoc cam cum 45k
Vitamin C 120k
Thanh tien: 165k
''';
      final result = ReceiptTextParser.parse(sample);
      expect(result.amount, 165000);
      expect(result.date, DateTime(2026, 12, 29));
      expect(result.suggestedCategoryId, 'exp_health');
    });
  });
}
