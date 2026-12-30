import 'package:cloud_firestore/cloud_firestore.dart';

class SharedWalletMember {
  const SharedWalletMember({
    required this.uid,
    required this.displayName,
    this.email,
    this.role = 'member',
    this.totalContributed = 0,
    this.totalSpent = 0,
  });

  final String uid;
  final String displayName;
  final String? email;

  /// `owner` | `member`
  final String role;
  final int totalContributed;
  final int totalSpent;

  int get netContribution => totalContributed - totalSpent;

  factory SharedWalletMember.fromMap(String uid, Map<String, dynamic> map) {
    return SharedWalletMember(
      uid: uid,
      displayName: (map['displayName'] as String?) ?? 'Thành viên',
      email: map['email'] as String?,
      role: (map['role'] as String?) ?? 'member',
      totalContributed: (map['totalContributed'] as num?)?.toInt() ?? 0,
      totalSpent: (map['totalSpent'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'displayName': displayName,
        'email': email,
        'role': role,
        'totalContributed': totalContributed,
        'totalSpent': totalSpent,
      };
}

class SharedWalletModel {
  const SharedWalletModel({
    required this.id,
    required this.name,
    this.description = '',
    this.iconKey = 'wallet',
    this.colorHex = '#1E40AF',
    this.currentBalance = 0,
    this.totalContributed = 0,
    this.totalSpent = 0,
    required this.inviteCode,
    required this.ownerUid,
    required this.memberUids,
    required this.members,
  });

  final String id;
  final String name;
  final String description;
  final String iconKey;
  final String colorHex;
  final int currentBalance;
  final int totalContributed;
  final int totalSpent;
  final String inviteCode;
  final String ownerUid;
  final List<String> memberUids;
  final Map<String, SharedWalletMember> members;

  factory SharedWalletModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    final rawMemberUids = data['memberUids'];
    final rawMembers = data['members'];
    final parsedMembers = <String, SharedWalletMember>{};
    if (rawMembers is Map) {
      rawMembers.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          parsedMembers[k.toString()] =
              SharedWalletMember.fromMap(k.toString(), v);
        } else if (v is Map) {
          parsedMembers[k.toString()] = SharedWalletMember.fromMap(
            k.toString(),
            Map<String, dynamic>.from(v),
          );
        }
      });
    }

    return SharedWalletModel(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Ví chung',
      description: (data['description'] as String?) ?? '',
      iconKey: (data['iconKey'] as String?) ?? 'wallet',
      colorHex: (data['colorHex'] as String?) ?? '#1E40AF',
      currentBalance: (data['currentBalance'] as num?)?.toInt() ?? 0,
      totalContributed: (data['totalContributed'] as num?)?.toInt() ?? 0,
      totalSpent: (data['totalSpent'] as num?)?.toInt() ?? 0,
      inviteCode: (data['inviteCode'] as String?) ?? '',
      ownerUid: (data['ownerUid'] as String?) ?? '',
      memberUids: rawMemberUids is List
          ? rawMemberUids.map((e) => e.toString()).toList()
          : const [],
      members: parsedMembers,
    );
  }
}

class SharedTransactionModel {
  const SharedTransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    this.categoryLabel = 'Chi chung',
    this.note = '',
    required this.createdByUid,
    required this.createdByName,
    required this.transactionDate,
    this.hasPendingWrites = false,
  });

  final String id;

  /// `contribute` (đóng quỹ) | `expense` (chi tiêu chung)
  final String type;
  final int amount;
  final String categoryLabel;
  final String note;
  final String createdByUid;
  final String createdByName;
  final DateTime transactionDate;
  final bool hasPendingWrites;

  bool get isContribute => type == 'contribute';
  bool get isExpense => type == 'expense';

  factory SharedTransactionModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    final ts = data['transactionDate'];
    return SharedTransactionModel(
      id: doc.id,
      type: (data['type'] as String?) ?? 'expense',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      categoryLabel: (data['categoryLabel'] as String?) ?? 'Chi chung',
      note: (data['note'] as String?) ?? '',
      createdByUid: (data['createdByUid'] as String?) ?? '',
      createdByName: (data['createdByName'] as String?) ?? 'Thành viên',
      transactionDate: ts is Timestamp ? ts.toDate() : DateTime.now(),
      hasPendingWrites: doc.metadata.hasPendingWrites,
    );
  }

  Map<String, dynamic> toMap() => {
        'type': type,
        'amount': amount,
        'categoryLabel': categoryLabel,
        'note': note,
        'createdByUid': createdByUid,
        'createdByName': createdByName,
        'transactionDate': Timestamp.fromDate(transactionDate),
        'createdAt': FieldValue.serverTimestamp(),
      };
}
