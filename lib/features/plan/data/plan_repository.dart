import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/recurring_rule_model.dart';
import 'package:quanlychitieu_app/core/models/savings_goal_model.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/features/transactions/data/transaction_repository.dart';
import 'package:uuid/uuid.dart';

class PlanRepository {
  PlanRepository({TransactionRepository? transactionRepository})
      : _txRepo = transactionRepository ?? TransactionRepository();

  final TransactionRepository _txRepo;
  static const _uuid = Uuid();

  // --- Savings Goals ---
  Stream<List<SavingsGoalModel>> watchGoals(String uid) {
    return FirestorePaths.savingsGoals(uid)
        .snapshots()
        .map((snap) => snap.docs.map(SavingsGoalModel.fromDoc).toList());
  }

  Future<void> saveGoal(
    String uid,
    SavingsGoalModel goal, {
    bool isNew = false,
  }) async {
    await FirestorePaths.savingsGoals(uid).doc(goal.id).set(
      goal.toMap(isNew: isNew),
      SetOptions(merge: true),
    );
  }

  Future<void> addContribution(
    String uid,
    SavingsGoalModel goal,
    int delta,
  ) async {
    final nextAmount = goal.currentAmount + delta;
    await FirestorePaths.savingsGoals(uid).doc(goal.id).update({
      'currentAmount': FieldValue.increment(delta),
      'status': nextAmount >= goal.targetAmount ? 'completed' : 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteGoal(String uid, String goalId) async {
    await FirestorePaths.savingsGoals(uid).doc(goalId).delete();
  }

  // --- Recurring Rules ---
  Stream<List<RecurringRuleModel>> watchRecurringRules(String uid) {
    return FirestorePaths.recurringRules(uid)
        .snapshots()
        .map((snap) => snap.docs.map(RecurringRuleModel.fromDoc).toList());
  }

  Future<void> saveRecurringRule(
    String uid,
    RecurringRuleModel rule, {
    bool isNew = false,
  }) async {
    await FirestorePaths.recurringRules(uid).doc(rule.id).set(
      rule.toMap(isNew: isNew),
      SetOptions(merge: true),
    );
  }

  Future<void> deleteRecurringRule(String uid, String ruleId) async {
    await FirestorePaths.recurringRules(uid).doc(ruleId).delete();
  }

  /// Ghi ngay một giao dịch từ quy tắc định kỳ và tự đẩy `nextRunDate` sang kỳ tiếp theo
  /// trong cùng 1 WriteBatch nguyên tử.
  Future<void> recordNow(
    String uid,
    RecurringRuleModel rule, {
    int firstDayOfMonth = 1,
  }) async {
    final now = DateTime.now();
    final tx = TransactionModel(
      id: _uuid.v4(),
      type: rule.type,
      amount: rule.amount,
      walletId: rule.walletId,
      categoryId: rule.categoryId,
      note: rule.note.isEmpty ? 'Giao dịch định kỳ' : rule.note,
      recurringId: rule.id,
      transactionDate: now,
      yearMonth: DateRangeHelper.billingCycleFor(
        now,
        firstDayOfMonth: firstDayOfMonth,
      ),
    );
    final batch = FirebaseFirestore.instance.batch();
    _txRepo.addTransactionToBatch(uid, batch, tx);
    batch.update(FirestorePaths.recurringRules(uid).doc(rule.id), {
      'nextRunDate': Timestamp.fromDate(rule.computeNextDate()),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
