import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/quick_template_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/features/plan/data/quick_template_repository.dart';

void main() {
  group('QuickTemplateModel', () {
    test('toMap and copyWith preserve fields accurately', () {
      const model = QuickTemplateModel(
        id: 't1',
        title: 'Cà phê sáng',
        type: 'expense',
        amount: 35000,
        categoryId: 'cat_food',
        walletId: 'w1',
        note: 'Highlands',
        iconKey: 'coffee',
        colorHex: '#D97706',
        usageCount: 3,
      );

      final map = model.toMap(isNew: true);
      expect(map['title'], 'Cà phê sáng');
      expect(map['type'], 'expense');
      expect(map['amount'], 35000);
      expect(map['categoryId'], 'cat_food');
      expect(map['walletId'], 'w1');
      expect(map['usageCount'], 3);
      expect(map.containsKey('createdAt'), isTrue);

      final updated = model.copyWith(amount: 40000, usageCount: 4);
      expect(updated.amount, 40000);
      expect(updated.usageCount, 4);
      expect(updated.title, 'Cà phê sáng');
      expect(updated.isIncome, isFalse);
    });
  });

  group('QuickTemplateRepository.buildStarterTemplates', () {
    test('matches existing wallets and expense categories', () {
      final wallets = [
        const WalletModel(
          id: 'w_cash',
          name: 'Tiền mặt',
          type: 'cash',
          initialBalance: 1000000,
          currentBalance: 1000000,
          iconKey: 'money',
          colorHex: '#059669',
        ),
      ];
      final categories = [
        const CategoryModel(
          id: 'c_food',
          name: 'Ăn uống',
          type: 'expense',
          iconKey: 'fork_knife',
          colorHex: '#EA580C',
          sortOrder: 1,
        ),
        const CategoryModel(
          id: 'c_move',
          name: 'Di chuyển',
          type: 'expense',
          iconKey: 'car',
          colorHex: '#0284C7',
          sortOrder: 2,
        ),
      ];

      final starters = QuickTemplateRepository.buildStarterTemplates(
        wallets: wallets,
        categories: categories,
      );

      expect(starters, hasLength(4));
      expect(starters[0].title, 'Cà phê sáng');
      expect(starters[0].amount, 35000);
      expect(starters[0].categoryId, 'c_food');
      expect(starters[0].walletId, 'w_cash');
      expect(starters[2].title, 'Gửi xe');
      expect(starters[2].categoryId, 'c_move');
      expect(starters[3].title, 'Đổ xăng');
      expect(starters[3].categoryId, 'c_move');
    });
  });
}
