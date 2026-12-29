import 'package:cloud_firestore/cloud_firestore.dart';

class DebtModel {
  const DebtModel({
    required this.id,
    required this.personName,
    required this.type,
    required this.amount,
    this.paidAmount = 0,
    this.dueDate,
    this.note = '',
    this.isSettled = false,
  });

  final String id;
  final String personName;

  /// `'lend'` (cho vay) | `'borrow'` (đi vay)
  final String type;
  final int amount;
  final int paidAmount;
  final DateTime? dueDate;
  final String note;
  final bool isSettled;

  bool get isLend => type == 'lend';
  bool get isBorrow => type == 'borrow';
  int get remainingAmount => (amount - paidAmount).clamp(0, amount);
  double get progress => amount <= 0 ? 0 : (paidAmount / amount).clamp(0.0, 1.0);

  factory DebtModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final ts = data['dueDate'];
    return DebtModel(
      id: doc.id,
      personName: (data['personName'] as String?) ?? 'Đối tác',
      type: (data['type'] as String?) ?? 'lend',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      paidAmount: (data['paidAmount'] as num?)?.toInt() ?? 0,
      dueDate: ts is Timestamp ? ts.toDate() : null,
      note: (data['note'] as String?) ?? '',
      isSettled: (data['isSettled'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'personName': personName,
        'type': type,
        'amount': amount,
        'paidAmount': paidAmount,
        'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
        'note': note,
        'isSettled': isSettled,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  DebtModel copyWith({
    String? personName,
    String? type,
    int? amount,
    int? paidAmount,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? note,
    bool? isSettled,
  }) {
    return DebtModel(
      id: id,
      personName: personName ?? this.personName,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      note: note ?? this.note,
      isSettled: isSettled ?? this.isSettled,
    );
  }
}
