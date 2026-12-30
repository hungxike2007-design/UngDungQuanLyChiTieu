import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.walletId,
    this.toWalletId,
    this.categoryId,
    this.note = '',
    this.tags = const [],
    this.receiptUrl,
    this.recurringId,
    required this.transactionDate,
    required this.yearMonth,
    this.hasPendingWrites = false,
  });

  final String id;

  /// `expense` | `income` | `transfer`
  final String type;
  final int amount;
  final String walletId;
  final String? toWalletId;
  final String? categoryId;
  final String note;
  final List<String> tags;
  final String? receiptUrl;
  final String? recurringId;
  final DateTime transactionDate;
  final String yearMonth;
  final bool hasPendingWrites;

  bool get isExpense => type == 'expense';
  bool get isIncome => type == 'income';
  bool get isTransfer => type == 'transfer';

  factory TransactionModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final ts = data['transactionDate'];
    final date = ts is Timestamp ? ts.toDate() : DateTime.now();
    final rawTags = data['tags'];
    return TransactionModel(
      id: doc.id,
      type: (data['type'] as String?) ?? 'expense',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      walletId: (data['walletId'] as String?) ?? '',
      toWalletId: data['toWalletId'] as String?,
      categoryId: data['categoryId'] as String?,
      note: (data['note'] as String?) ?? '',
      tags: rawTags is List ? rawTags.map((e) => e.toString()).toList() : const [],
      receiptUrl: data['receiptUrl'] as String?,
      recurringId: data['recurringId'] as String?,
      transactionDate: date,
      yearMonth: (data['yearMonth'] as String?) ??
          '${date.year}-${date.month.toString().padLeft(2, '0')}',
      hasPendingWrites: doc.metadata.hasPendingWrites,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'type': type,
        'amount': amount,
        'walletId': walletId,
        'toWalletId': toWalletId,
        'categoryId': categoryId,
        'note': note,
        'noteLowercase': note.toLowerCase(),
        'tags': tags,
        'receiptUrl': receiptUrl,
        'recurringId': recurringId,
        'transactionDate': Timestamp.fromDate(transactionDate),
        'yearMonth': yearMonth,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  TransactionModel copyWith({
    String? id,
    String? type,
    int? amount,
    String? walletId,
    String? toWalletId,
    bool clearToWalletId = false,
    String? categoryId,
    bool clearCategoryId = false,
    String? note,
    List<String>? tags,
    DateTime? transactionDate,
    String? yearMonth,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      walletId: walletId ?? this.walletId,
      toWalletId: clearToWalletId ? null : (toWalletId ?? this.toWalletId),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      note: note ?? this.note,
      tags: tags ?? this.tags,
      receiptUrl: receiptUrl,
      recurringId: recurringId,
      transactionDate: transactionDate ?? this.transactionDate,
      yearMonth: yearMonth ?? this.yearMonth,
      hasPendingWrites: hasPendingWrites,
    );
  }
}
