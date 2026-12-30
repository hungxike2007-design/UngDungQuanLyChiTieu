import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/features/transactions/domain/smart_transaction_parser.dart';

void main() {
  final sampleWallets = [
    const WalletModel(
      id: 'wallet_cash',
      name: 'Tiền mặt',
      type: 'cash',
      initialBalance: 0,
      currentBalance: 1000000,
      iconKey: 'money',
      colorHex: '#059669',
    ),
    const WalletModel(
      id: 'wallet_bank',
      name: 'Tài khoản ngân hàng',
      type: 'bank',
      initialBalance: 0,
      currentBalance: 15000000,
      iconKey: 'bank',
      colorHex: '#1E40AF',
    ),
    const WalletModel(
      id: 'wallet_ewallet',
      name: 'Ví điện tử',
      type: 'ewallet',
      initialBalance: 0,
      currentBalance: 500000,
      iconKey: 'wallet',
      colorHex: '#7C3AED',
    ),
  ];

  final sampleCategories = [
    const CategoryModel(
      id: 'exp_food',
      name: 'Ăn uống',
      type: 'expense',
      iconKey: 'fork_knife',
      colorHex: '#EA580C',
    ),
    const CategoryModel(
      id: 'exp_coffee',
      name: 'Cà phê & Đồ uống',
      type: 'expense',
      iconKey: 'coffee',
      colorHex: '#92400E',
    ),
    const CategoryModel(
      id: 'exp_transport',
      name: 'Di chuyển & Xăng xe',
      type: 'expense',
      iconKey: 'car',
      colorHex: '#2563EB',
    ),
    const CategoryModel(
      id: 'exp_bills',
      name: 'Hóa đơn & Tiện ích',
      type: 'expense',
      iconKey: 'lightning',
      colorHex: '#D97706',
    ),
    const CategoryModel(
      id: 'exp_pets',
      name: 'Thú cưng',
      type: 'expense',
      iconKey: 'paw_print',
      colorHex: '#DB2777',
    ),
    const CategoryModel(
      id: 'inc_salary',
      name: 'Lương',
      type: 'income',
      iconKey: 'briefcase',
      colorHex: '#059669',
    ),
    const CategoryModel(
      id: 'inc_bonus',
      name: 'Thưởng & Hoa hồng',
      type: 'income',
      iconKey: 'trophy',
      colorHex: '#D97706',
    ),
  ];

  final fixedNow = DateTime(2026, 12, 30, 15, 0);

  group('SmartTransactionParser (Vietnamese Voice & Natural Language Input)', () {
    test('parses expense with k shorthand, food category, and ewallet alias inference', () {
      final draft = SmartTransactionParser.parse(
        'ăn phở sáng 45k ví momo',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );

      expect(draft.type, 'expense');
      expect(draft.amount, 45000);
      expect(draft.categoryId, 'exp_food');
      expect(draft.walletId, 'wallet_ewallet');
      expect(draft.note, 'Ăn phở sáng');
    });

    test('parses income with tr shorthand and bank alias inference', () {
      final draft = SmartTransactionParser.parse(
        'nhận lương 15tr vào vietcombank',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );

      expect(draft.type, 'income');
      expect(draft.amount, 15000000);
      expect(draft.categoryId, 'inc_salary');
      expect(draft.walletId, 'wallet_bank');
      expect(draft.note, 'Nhận lương');
    });

    test('parses transfer between two wallets accurately', () {
      final draft = SmartTransactionParser.parse(
        'Chuyển 2 triệu từ ngân hàng sang tiền mặt',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );

      expect(draft.type, 'transfer');
      expect(draft.amount, 2000000);
      expect(draft.walletId, 'wallet_bank');
      expect(draft.toWalletId, 'wallet_cash');
      expect(draft.categoryId, isNull);
    });

    test('parses transfer with implicit bank source when withdrawing cash', () {
      final draft = SmartTransactionParser.parse(
        'rút 1tr5 về tiền mặt',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );

      expect(draft.type, 'transfer');
      expect(draft.amount, 1500000);
      expect(draft.walletId, 'wallet_bank');
      expect(draft.toWalletId, 'wallet_cash');
    });

    test('parses spoken Vietnamese number words and slang amounts', () {
      final spoken1 = SmartTransactionParser.parse(
        'mua quà sinh nhật một triệu rưỡi',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );
      expect(spoken1.amount, 1500000);

      final spoken2 = SmartTransactionParser.parse(
        'đổ xăng hai trăm năm mươi nghìn',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );
      expect(spoken2.amount, 250000);
      expect(spoken2.categoryId, 'exp_transport');

      final spoken3 = SmartTransactionParser.parse(
        'ăn trưa năm chục',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );
      expect(spoken3.amount, 50000);

      final slang1 = SmartTransactionParser.parse(
        'nhậu cuối tuần 2 xị',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );
      expect(slang1.amount, 200000);

      final compact = SmartTransactionParser.parse(
        'đóng tiền điện 1tr25',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );
      expect(compact.amount, 1250000);
      expect(compact.categoryId, 'exp_bills');
    });

    test('parses relative dates, explicit dates, and hashtags', () {
      final yesterday = SmartTransactionParser.parse(
        'Hôm qua cà phê 55k #ban-be #cuoi-tuan',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );

      expect(yesterday.amount, 55000);
      expect(yesterday.categoryId, 'exp_coffee');
      expect(yesterday.transactionDate?.year, 2026);
      expect(yesterday.transactionDate?.month, 12);
      expect(yesterday.transactionDate?.day, 29);
      expect(yesterday.tags, ['ban-be', 'cuoi-tuan']);
      expect(yesterday.note, 'Cà phê');

      final explicit = SmartTransactionParser.parse(
        'ngày 25/12 ăn tối 320.000đ',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );
      expect(explicit.amount, 320000);
      expect(explicit.transactionDate?.month, 12);
      expect(explicit.transactionDate?.day, 25);
    });

    test('prioritizes exact custom Firestore wallet and category names', () {
      final customWallets = [
        ...sampleWallets,
        const WalletModel(
          id: 'wallet_momo_custom',
          name: 'MoMo Cá Nhân',
          type: 'ewallet',
          initialBalance: 0,
          currentBalance: 300000,
          iconKey: 'wallet',
          colorHex: '#DB2777',
        ),
      ];

      final draft = SmartTransactionParser.parse(
        'mua pate thú cưng 80k ví momo',
        wallets: customWallets,
        categories: sampleCategories,
        now: fixedNow,
      );

      expect(draft.amount, 80000);
      expect(draft.categoryId, 'exp_pets');
      expect(draft.walletId, 'wallet_momo_custom');
    });

    test('handles missing amount gracefully without crashing', () {
      final draft = SmartTransactionParser.parse(
        'ăn trưa cùng đồng nghiệp',
        wallets: sampleWallets,
        categories: sampleCategories,
        now: fixedNow,
      );

      expect(draft.hasAmount, isFalse);
      expect(draft.type, 'expense');
      expect(draft.categoryId, 'exp_food');
      expect(draft.note, 'Ăn trưa cùng đồng nghiệp');
    });
  });
}
