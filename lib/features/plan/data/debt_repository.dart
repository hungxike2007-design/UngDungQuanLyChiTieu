import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/debt_model.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/features/transactions/data/transaction_repository.dart';
import 'package:uuid/uuid.dart';

class DebtRepository {
  DebtRepository({
    FirebaseFirestore? db,
    TransactionRepository? transactionRepository,
  })  : _db = db ?? FirebaseFirestore.instance,
        _txRepo = transactionRepository ?? TransactionRepository();

  final FirebaseFirestore _db;
  final TransactionRepository _txRepo;
  static const _uuid = Uuid();

  Stream<List<DebtModel>> watchDebts(String uid) {
    return FirestorePaths.debts(uid).snapshots().map(
          (snap) => snap.docs.map(DebtModel.fromDoc).toList()
            ..sort((a, b) {
              if (a.isSettled != b.isSettled) {
                return a.isSettled ? 1 : -1;
              }
              if (a.dueDate != null && b.dueDate != null) {
                return a.dueDate!.compareTo(b.dueDate!);
              }
              return a.dueDate != null ? -1 : 1;
            }),
        );
  }

  Future<void> saveDebt(
    String uid,
    DebtModel debt, {
    bool isNew = false,
  }) async {
    await FirestorePaths.debtDoc(uid, debt.id).set(
      debt.toMap(isNew: isNew),
      SetOptions(merge: true),
    );
  }

  Future<void> deleteDebt(String uid, String debtId) async {
    await FirestorePaths.debtDoc(uid, debtId).delete();
  }

  /// Ghi nhận thanh toán / tất toán khoản nợ và tạo giao dịch thu/chi vào ví tương ứng
  /// trong cùng 1 WriteBatch nguyên tử.
  Future<void> recordPayment(
    String uid, {
    required DebtModel debt,
    required int payAmount,
    required String walletId,
    String? categoryId,
    int firstDayOfMonth = 1,
  }) async {
    final nextPaid = (debt.paidAmount + payAmount).clamp(0, debt.amount);
    final settled = nextPaid >= debt.amount;
    final now = DateTime.now();

    // Cho vay -> thu hồi nợ ('income'); Đi vay -> trả nợ ('expense')
    final txType = debt.isLend ? 'income' : 'expense';
    final tx = TransactionModel(
      id: _uuid.v4(),
      type: txType,
      amount: payAmount,
      walletId: walletId,
      categoryId: categoryId,
      note: debt.isLend
          ? 'Thu nợ: ${debt.personName}'
          : 'Trả nợ: ${debt.personName}',
      transactionDate: now,
      yearMonth: DateRangeHelper.billingCycleFor(
        now,
        firstDayOfMonth: firstDayOfMonth,
      ),
    );

    final batch = _db.batch();
    batch.update(FirestorePaths.debtDoc(uid, debt.id), {
      'paidAmount': nextPaid,
      'isSettled': settled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _txRepo.addTransactionToBatch(uid, batch, tx);
    await batch.commit();
  }
}
