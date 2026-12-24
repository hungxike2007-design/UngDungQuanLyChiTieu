import 'package:cloud_firestore/cloud_firestore.dart';

class SavingsGoalModel {
  const SavingsGoalModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    this.currentAmount = 0,
    this.targetDate,
    this.iconKey = 'target',
    this.colorHex = '#059669',
    this.status = 'active',
  });

  final String id;
  final String name;
  final int targetAmount;
  final int currentAmount;
  final DateTime? targetDate;
  final String iconKey;
  final String colorHex;
  final String status;

  double get progress =>
      targetAmount <= 0 ? 0 : (currentAmount / targetAmount).clamp(0.0, 1.0);

  bool get isCompleted => currentAmount >= targetAmount && targetAmount > 0;

  factory SavingsGoalModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final ts = data['targetDate'];
    return SavingsGoalModel(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Mục tiêu',
      targetAmount: (data['targetAmount'] as num?)?.toInt() ?? 0,
      currentAmount: (data['currentAmount'] as num?)?.toInt() ?? 0,
      targetDate: ts is Timestamp ? ts.toDate() : null,
      iconKey: (data['iconKey'] as String?) ?? 'target',
      colorHex: (data['colorHex'] as String?) ?? '#059669',
      status: (data['status'] as String?) ?? 'active',
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'name': name,
        'targetAmount': targetAmount,
        'currentAmount': currentAmount,
        'targetDate': targetDate != null ? Timestamp.fromDate(targetDate!) : null,
        'iconKey': iconKey,
        'colorHex': colorHex,
        'status': status,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
