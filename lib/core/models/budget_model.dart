import 'package:cloud_firestore/cloud_firestore.dart';

class BudgetModel {
  const BudgetModel({
    required this.id,
    this.categoryId,
    required this.amountLimit,
    required this.yearMonth,
    this.alertThreshold = 80,
    this.rolloverEnabled = false,
  });

  final String id;

  /// `null` = Ngân sách tổng toàn tháng.
  final String? categoryId;
  final int amountLimit;

  /// `"YYYY-MM"` hoặc `"recurring"` (áp dụng mặc định mọi tháng).
  final String yearMonth;
  final int alertThreshold;
  final bool rolloverEnabled;

  bool get isOverall => categoryId == null || categoryId!.isEmpty;

  factory BudgetModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return BudgetModel(
      id: doc.id,
      categoryId: data['categoryId'] as String?,
      amountLimit: (data['amountLimit'] as num?)?.toInt() ?? 0,
      yearMonth: (data['yearMonth'] as String?) ?? 'recurring',
      alertThreshold: (data['alertThreshold'] as num?)?.toInt() ?? 80,
      rolloverEnabled: (data['rolloverEnabled'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'categoryId': categoryId,
        'amountLimit': amountLimit,
        'yearMonth': yearMonth,
        'alertThreshold': alertThreshold,
        'rolloverEnabled': rolloverEnabled,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
