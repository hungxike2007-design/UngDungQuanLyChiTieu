import 'package:cloud_firestore/cloud_firestore.dart';

class WalletModel {
  const WalletModel({
    required this.id,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.currentBalance,
    this.currency = 'VND',
    required this.iconKey,
    required this.colorHex,
    this.includeInTotal = true,
    this.isArchived = false,
    this.sortOrder = 0,
    this.creditLimit,
    this.statementDay,
    this.dueDay,
  });

  final String id;
  final String name;

  /// `cash` | `bank` | `ewallet` | `credit` | `saving`
  final String type;
  final int initialBalance;
  final int currentBalance;
  final String currency;
  final String iconKey;
  final String colorHex;
  final bool includeInTotal;
  final bool isArchived;
  final int sortOrder;
  final int? creditLimit;
  final int? statementDay;
  final int? dueDay;

  String get typeLabel => switch (type) {
        'cash' => 'Tiền mặt',
        'bank' => 'Ngân hàng',
        'ewallet' => 'Ví điện tử',
        'credit' => 'Thẻ tín dụng',
        'saving' => 'Tiết kiệm',
        _ => 'Khác',
      };

  int? get remainingCreditLimit {
    if (type != 'credit' || creditLimit == null) return null;
    return creditLimit! + currentBalance;
  }

  factory WalletModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return WalletModel(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Ví',
      type: (data['type'] as String?) ?? 'cash',
      initialBalance: (data['initialBalance'] as num?)?.toInt() ?? 0,
      currentBalance: (data['currentBalance'] as num?)?.toInt() ?? 0,
      currency: (data['currency'] as String?) ?? 'VND',
      iconKey: (data['iconKey'] as String?) ?? 'wallet',
      colorHex: (data['colorHex'] as String?) ?? '#1E40AF',
      includeInTotal: (data['includeInTotal'] as bool?) ?? true,
      isArchived: (data['isArchived'] as bool?) ?? false,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      creditLimit: (data['creditLimit'] as num?)?.toInt(),
      statementDay: (data['statementDay'] as num?)?.toInt(),
      dueDay: (data['dueDay'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'name': name,
        'type': type,
        'initialBalance': initialBalance,
        'currentBalance': currentBalance,
        'currency': currency,
        'iconKey': iconKey,
        'colorHex': colorHex,
        'includeInTotal': includeInTotal,
        'isArchived': isArchived,
        'sortOrder': sortOrder,
        if (type == 'credit' && creditLimit != null) 'creditLimit': creditLimit else if (!isNew) 'creditLimit': FieldValue.delete(),
        if (statementDay != null) 'statementDay': statementDay,
        if (dueDay != null) 'dueDay': dueDay,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  WalletModel copyWith({
    String? name,
    String? type,
    int? initialBalance,
    int? currentBalance,
    String? iconKey,
    String? colorHex,
    bool? includeInTotal,
    bool? isArchived,
    int? sortOrder,
    int? creditLimit,
    bool clearCreditLimit = false,
    int? statementDay,
    int? dueDay,
  }) {
    return WalletModel(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      currency: currency,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
      creditLimit: clearCreditLimit ? null : (creditLimit ?? this.creditLimit),
      statementDay: statementDay ?? this.statementDay,
      dueDay: dueDay ?? this.dueDay,
    );
  }
}
