import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/budget_model.dart';

class BudgetRepository {
  Stream<List<BudgetModel>> watchBudgets(String uid) {
    return FirestorePaths.budgets(uid)
        .snapshots()
        .map((snap) => snap.docs.map(BudgetModel.fromDoc).toList());
  }

  Future<void> saveBudget(
    String uid,
    BudgetModel budget, {
    bool isNew = false,
  }) async {
    await FirestorePaths.budgetDoc(uid, budget.id).set(
      budget.toMap(isNew: isNew),
      SetOptions(merge: true),
    );
  }

  Future<void> deleteBudget(String uid, String budgetId) async {
    await FirestorePaths.budgetDoc(uid, budgetId).delete();
  }
}
