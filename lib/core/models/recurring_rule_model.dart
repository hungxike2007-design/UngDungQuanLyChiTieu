import 'package:cloud_firestore/cloud_firestore.dart';

class RecurringRuleModel {
  const RecurringRuleModel({
    required this.id,
    required this.walletId,
    required this.categoryId,
    required this.type,
    required this.amount,
    this.note = '',
    this.frequency = 'monthly',
    required this.nextRunDate,
    this.isActive = true,
  });

  final String id;
  final String walletId;
  final String categoryId;

  /// `expense` | `income`
  final String type;
  final int amount;
  final String note;

  /// `daily` | `weekly` | `monthly` | `yearly`
  final String frequency;
  final DateTime nextRunDate;
  final bool isActive;

  String get frequencyLabel => switch (frequency) {
        'daily' => 'Hằng ngày',
        'weekly' => 'Hằng tuần',
        'monthly' => 'Hằng tháng',
        'yearly' => 'Hằng năm',
        _ => 'Hằng tháng',
      };

  DateTime computeNextDate() {
    switch (frequency) {
      case 'daily':
        return nextRunDate.add(const Duration(days: 1));
      case 'weekly':
        return nextRunDate.add(const Duration(days: 7));
      case 'yearly':
        final maxDay =
            DateTime(nextRunDate.year + 1, nextRunDate.month + 1, 0).day;
        return DateTime(
          nextRunDate.year + 1,
          nextRunDate.month,
          nextRunDate.day > maxDay ? maxDay : nextRunDate.day,
        );
      default:
        final targetMonth = nextRunDate.month == 12 ? 1 : nextRunDate.month + 1;
        final targetYear =
            nextRunDate.month == 12 ? nextRunDate.year + 1 : nextRunDate.year;
        final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
        return DateTime(
          targetYear,
          targetMonth,
          nextRunDate.day > maxDay ? maxDay : nextRunDate.day,
        );
    }
  }

  factory RecurringRuleModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    final ts = data['nextRunDate'];
    return RecurringRuleModel(
      id: doc.id,
      walletId: (data['walletId'] as String?) ?? '',
      categoryId: (data['categoryId'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'expense',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      note: (data['note'] as String?) ?? '',
      frequency: (data['frequency'] as String?) ?? 'monthly',
      nextRunDate: ts is Timestamp ? ts.toDate() : DateTime.now(),
      isActive: (data['isActive'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'walletId': walletId,
        'categoryId': categoryId,
        'type': type,
        'amount': amount,
        'note': note,
        'frequency': frequency,
        'nextRunDate': Timestamp.fromDate(nextRunDate),
        'isActive': isActive,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
