import 'package:cloud_firestore/cloud_firestore.dart';

/// Đường dẫn chuẩn cho tất cả collection & document trong Cloud Firestore.
/// Toàn bộ dữ liệu được cô lập theo `users/{uid}/...` khớp với `firestore.rules`.
abstract final class FirestorePaths {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>> userDoc(String uid) =>
      _db.collection('users').doc(uid);

  static CollectionReference<Map<String, dynamic>> wallets(String uid) =>
      userDoc(uid).collection('wallets');

  static DocumentReference<Map<String, dynamic>> walletDoc(
    String uid,
    String walletId,
  ) => wallets(uid).doc(walletId);

  static CollectionReference<Map<String, dynamic>> categories(String uid) =>
      userDoc(uid).collection('categories');

  static DocumentReference<Map<String, dynamic>> categoryDoc(
    String uid,
    String categoryId,
  ) => categories(uid).doc(categoryId);

  static CollectionReference<Map<String, dynamic>> transactions(String uid) =>
      userDoc(uid).collection('transactions');

  static DocumentReference<Map<String, dynamic>> transactionDoc(
    String uid,
    String txId,
  ) => transactions(uid).doc(txId);

  static CollectionReference<Map<String, dynamic>> monthlySummaries(
    String uid,
  ) => userDoc(uid).collection('monthly_summaries');

  static DocumentReference<Map<String, dynamic>> monthlySummaryDoc(
    String uid,
    String yearMonth,
  ) => monthlySummaries(uid).doc(yearMonth);

  static CollectionReference<Map<String, dynamic>> budgets(String uid) =>
      userDoc(uid).collection('budgets');

  static DocumentReference<Map<String, dynamic>> budgetDoc(
    String uid,
    String budgetId,
  ) => budgets(uid).doc(budgetId);

  static CollectionReference<Map<String, dynamic>> recurringRules(String uid) =>
      userDoc(uid).collection('recurring_rules');

  static CollectionReference<Map<String, dynamic>> savingsGoals(String uid) =>
      userDoc(uid).collection('savings_goals');

  static CollectionReference<Map<String, dynamic>> debts(String uid) =>
      userDoc(uid).collection('debts');

  static DocumentReference<Map<String, dynamic>> debtDoc(
    String uid,
    String debtId,
  ) => debts(uid).doc(debtId);

  static CollectionReference<Map<String, dynamic>> quickTemplates(
    String uid,
  ) => userDoc(uid).collection('quick_templates');

  static DocumentReference<Map<String, dynamic>> quickTemplateDoc(
    String uid,
    String templateId,
  ) => quickTemplates(uid).doc(templateId);
}
