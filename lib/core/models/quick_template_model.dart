import 'package:cloud_firestore/cloud_firestore.dart';

class QuickTemplateModel {
  const QuickTemplateModel({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    this.categoryId,
    this.walletId,
    this.note,
    this.iconKey = 'flash_on',
    this.colorHex = '#F59E0B',
    this.usageCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String type; // 'expense' | 'income'
  final int amount;
  final String? categoryId;
  final String? walletId;
  final String? note;
  final String iconKey;
  final String colorHex;
  final int usageCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isIncome => type == 'income';

  factory QuickTemplateModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return QuickTemplateModel.fromMap(doc.id, doc.data() ?? const {});
  }

  factory QuickTemplateModel.fromMap(String id, Map<String, dynamic> data) {
    return QuickTemplateModel(
      id: id,
      title: (data['title'] as String?) ?? 'Mẫu nhanh',
      type: (data['type'] as String?) == 'income' ? 'income' : 'expense',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      categoryId: data['categoryId'] as String?,
      walletId: data['walletId'] as String?,
      note: data['note'] as String?,
      iconKey: (data['iconKey'] as String?) ?? 'flash_on',
      colorHex: (data['colorHex'] as String?) ?? '#F59E0B',
      usageCount: (data['usageCount'] as num?)?.toInt() ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toEmbeddedMap() => {
    'title': title,
    'type': type,
    'amount': amount,
    'categoryId': categoryId,
    'walletId': walletId,
    'note': note,
    'iconKey': iconKey,
    'colorHex': colorHex,
    'usageCount': usageCount,
    'updatedAt': Timestamp.now(),
  };

  QuickTemplateModel copyWith({
    String? id,
    String? title,
    String? type,
    int? amount,
    String? categoryId,
    String? walletId,
    String? note,
    String? iconKey,
    String? colorHex,
    int? usageCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return QuickTemplateModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      note: note ?? this.note,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      usageCount: usageCount ?? this.usageCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
    'title': title,
    'type': type,
    'amount': amount,
    'categoryId': categoryId,
    'walletId': walletId,
    'note': note,
    'iconKey': iconKey,
    'colorHex': colorHex,
    'usageCount': usageCount,
    if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
