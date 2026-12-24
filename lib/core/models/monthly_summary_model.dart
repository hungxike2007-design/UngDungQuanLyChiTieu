import 'package:cloud_firestore/cloud_firestore.dart';

class MonthlySummaryModel {
  const MonthlySummaryModel({
    required this.yearMonth,
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.txCount = 0,
    this.expenseByCategory = const {},
    this.incomeByCategory = const {},
  });

  final String yearMonth;
  final int totalIncome;
  final int totalExpense;
  final int txCount;
  final Map<String, int> expenseByCategory;
  final Map<String, int> incomeByCategory;

  int get netFlow => totalIncome - totalExpense;

  factory MonthlySummaryModel.empty(String yearMonth) =>
      MonthlySummaryModel(yearMonth: yearMonth);

  factory MonthlySummaryModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) return MonthlySummaryModel.empty(doc.id);

    Map<String, int> parseCategoryMap(dynamic raw) {
      if (raw is! Map) return const {};
      final result = <String, int>{};
      raw.forEach((key, value) {
        final v = (value as num?)?.toInt() ?? 0;
        if (v > 0) result[key.toString()] = v;
      });
      return result;
    }

    return MonthlySummaryModel(
      yearMonth: (data['yearMonth'] as String?) ?? doc.id,
      totalIncome: (data['totalIncome'] as num?)?.toInt() ?? 0,
      totalExpense: (data['totalExpense'] as num?)?.toInt() ?? 0,
      txCount: (data['txCount'] as num?)?.toInt() ?? 0,
      expenseByCategory: parseCategoryMap(data['expenseByCategory']),
      incomeByCategory: parseCategoryMap(data['incomeByCategory']),
    );
  }
}
