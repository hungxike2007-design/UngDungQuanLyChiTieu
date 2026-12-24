import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/features/transactions/domain/transaction_delta_calculator.dart';

void main() {
  TransactionModel makeTx({
    String id = 'tx1',
    String type = 'expense',
    int amount = 50000,
    String walletId = 'w_cash',
    String? toWalletId,
    String? categoryId = 'exp_food',
    String yearMonth = '2026-12',
  }) {
    return TransactionModel(
      id: id,
      type: type,
      amount: amount,
      walletId: walletId,
      toWalletId: toWalletId,
      categoryId: categoryId,
      transactionDate: DateTime(2026, 12, 24),
      yearMonth: yearMonth,
    );
  }

  group('TransactionDeltaCalculator (8 WriteBatch scenarios)', () {
    test('1. Create expense decreases wallet and increments expense summary', () {
      final delta = TransactionDeltaCalculator.forCreate(makeTx());
      expect(delta.walletDeltas, {'w_cash': -50000});
      final s = delta.summaryDeltas['2026-12']!;
      expect(s.expenseDelta, 50000);
      expect(s.incomeDelta, 0);
      expect(s.txCountDelta, 1);
      expect(s.expenseByCategoryDelta, {'exp_food': 50000});
    });

    test('2. Create income increases wallet and increments income summary', () {
      final delta = TransactionDeltaCalculator.forCreate(
        makeTx(type: 'income', amount: 15000000, categoryId: 'inc_salary'),
      );
      expect(delta.walletDeltas, {'w_cash': 15000000});
      final s = delta.summaryDeltas['2026-12']!;
      expect(s.incomeDelta, 15000000);
      expect(s.expenseDelta, 0);
      expect(s.incomeByCategoryDelta, {'inc_salary': 15000000});
    });

    test('3. Create transfer moves money between wallets without affecting income/expense', () {
      final delta = TransactionDeltaCalculator.forCreate(
        makeTx(
          type: 'transfer',
          amount: 2000000,
          walletId: 'w_bank',
          toWalletId: 'w_cash',
          categoryId: null,
        ),
      );
      expect(delta.walletDeltas, {'w_bank': -2000000, 'w_cash': 2000000});
      final s = delta.summaryDeltas['2026-12']!;
      expect(s.incomeDelta, 0);
      expect(s.expenseDelta, 0);
      expect(s.txCountDelta, 1);
    });

    test('4. Update expense amount produces clean net delta', () {
      final oldTx = makeTx(amount: 50000);
      final newTx = makeTx(amount: 80000);
      final delta = TransactionDeltaCalculator.forUpdate(oldTx, newTx);
      expect(delta.walletDeltas, {'w_cash': -30000});
      final s = delta.summaryDeltas['2026-12']!;
      expect(s.expenseDelta, 30000);
      expect(s.txCountDelta, 0);
      expect(s.expenseByCategoryDelta, {'exp_food': 30000});
    });

    test('5. Update expense changing wallet and category reverses old and applies new', () {
      final oldTx = makeTx(walletId: 'w_cash', categoryId: 'exp_food');
      final newTx = makeTx(walletId: 'w_bank', categoryId: 'exp_coffee');
      final delta = TransactionDeltaCalculator.forUpdate(oldTx, newTx);
      expect(delta.walletDeltas, {'w_cash': 50000, 'w_bank': -50000});
      final s = delta.summaryDeltas['2026-12']!;
      expect(s.expenseDelta, 0);
      expect(s.expenseByCategoryDelta, {'exp_food': -50000, 'exp_coffee': 50000});
    });

    test('6. Update changing type from expense to income swings balance by 2x', () {
      final oldTx = makeTx(type: 'expense', amount: 100000, categoryId: 'exp_food');
      final newTx = makeTx(type: 'income', amount: 100000, categoryId: 'inc_other');
      final delta = TransactionDeltaCalculator.forUpdate(oldTx, newTx);
      expect(delta.walletDeltas, {'w_cash': 200000});
      final s = delta.summaryDeltas['2026-12']!;
      expect(s.expenseDelta, -100000);
      expect(s.incomeDelta, 100000);
      expect(s.expenseByCategoryDelta, {'exp_food': -100000});
      expect(s.incomeByCategoryDelta, {'inc_other': 100000});
    });

    test('7. Update moving transaction across months updates both monthly summaries', () {
      final oldTx = makeTx(amount: 120000, yearMonth: '2026-11');
      final newTx = makeTx(amount: 120000, yearMonth: '2026-12');
      final delta = TransactionDeltaCalculator.forUpdate(oldTx, newTx);
      expect(delta.walletDeltas, isEmpty);
      expect(delta.summaryDeltas['2026-11']!.expenseDelta, -120000);
      expect(delta.summaryDeltas['2026-11']!.txCountDelta, -1);
      expect(delta.summaryDeltas['2026-12']!.expenseDelta, 120000);
      expect(delta.summaryDeltas['2026-12']!.txCountDelta, 1);
    });

    test('8. Delete expense reverses wallet and summary accurately', () {
      final delta = TransactionDeltaCalculator.forDelete(makeTx(amount: 75000));
      expect(delta.walletDeltas, {'w_cash': 75000});
      final s = delta.summaryDeltas['2026-12']!;
      expect(s.expenseDelta, -75000);
      expect(s.txCountDelta, -1);
      expect(s.expenseByCategoryDelta, {'exp_food': -75000});
    });
  });
}
