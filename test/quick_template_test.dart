import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/core/models/quick_template_model.dart';
import 'package:quanlychitieu_app/features/plan/data/quick_template_repository.dart';

void main() {
  group('QuickTemplateRepository.filterMissingStarterTemplates', () {
    final starters = QuickTemplateRepository.buildStarterTemplates(
      wallets: const [],
      categories: const [],
    );

    test('returns all starter templates when existing list is empty', () {
      final missing = QuickTemplateRepository.filterMissingStarterTemplates(
        existing: const [],
        starters: starters,
      );
      expect(missing.length, starters.length);
    });

    test('filters out duplicates regardless of case, spacing, or edited amount', () {
      final existing = [
        const QuickTemplateModel(
          id: '1',
          title: '  cà phê sáng ',
          type: 'expense',
          amount: 35000,
        ),
        const QuickTemplateModel(
          id: '2',
          title: 'ĂN TRƯA',
          type: 'expense',
          amount: 30000,
        ),
      ];

      final missing = QuickTemplateRepository.filterMissingStarterTemplates(
        existing: existing,
        starters: starters,
      );

      expect(missing.map((e) => e.title).toList(), ['Gửi xe', 'Đổ xăng']);
    });

    test('returns empty list when all starter templates already exist', () {
      final missing = QuickTemplateRepository.filterMissingStarterTemplates(
        existing: starters,
        starters: starters,
      );
      expect(missing, isEmpty);
    });

    test('keeps starter when same title has different transaction type', () {
      final existing = [
        const QuickTemplateModel(
          id: '1',
          title: 'Cà phê sáng',
          type: 'income',
          amount: 35000,
        ),
      ];

      final missing = QuickTemplateRepository.filterMissingStarterTemplates(
        existing: existing,
        starters: starters,
      );

      expect(missing.any((e) => e.title == 'Cà phê sáng'), isTrue);
    });
  });
}
