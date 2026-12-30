import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/features/shared_wallets/domain/shared_wallet_model.dart';
import 'package:uuid/uuid.dart';

class SharedWalletRepository {
  SharedWalletRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _uuid = Uuid();

  CollectionReference<Map<String, dynamic>> get _walletsCol =>
      _db.collection('shared_wallets');

  CollectionReference<Map<String, dynamic>> _txsCol(String walletId) =>
      _walletsCol.doc(walletId).collection('transactions');

  Stream<List<SharedWalletModel>> watchMySharedWallets(String uid) {
    return _walletsCol
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map((snap) => snap.docs.map(SharedWalletModel.fromDoc).toList());
  }

  Stream<SharedWalletModel?> watchSharedWallet(String walletId) {
    return _walletsCol.doc(walletId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return SharedWalletModel.fromDoc(doc);
    });
  }

  Stream<List<SharedTransactionModel>> watchTransactions(
    String walletId, {
    int limit = 100,
  }) {
    return _txsCol(walletId)
        .orderBy('transactionDate', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map(SharedTransactionModel.fromDoc).toList());
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    return List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<String> createSharedWallet({
    required String ownerUid,
    required String ownerName,
    String? ownerEmail,
    required String name,
    String description = '',
    String iconKey = 'wallet',
    String colorHex = '#1E40AF',
  }) async {
    final id = _uuid.v4();
    final inviteCode = _generateInviteCode();

    await _walletsCol.doc(id).set({
      'name': name.trim(),
      'description': description.trim(),
      'iconKey': iconKey,
      'colorHex': colorHex,
      'currentBalance': 0,
      'totalContributed': 0,
      'totalSpent': 0,
      'inviteCode': inviteCode,
      'ownerUid': ownerUid,
      'memberUids': [ownerUid],
      'members': {
        ownerUid: SharedWalletMember(
          uid: ownerUid,
          displayName: ownerName,
          email: ownerEmail,
          role: 'owner',
        ).toMap(),
      },
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return id;
  }

  /// Tham gia ví chung bằng mã mời 6 ký tự (ví dụ: `QCT8K2`).
  Future<SharedWalletModel> joinByInviteCode({
    required String inviteCode,
    required String uid,
    required String displayName,
    String? email,
  }) async {
    final cleanCode = inviteCode.trim().toUpperCase();
    final query = await _walletsCol
        .where('inviteCode', isEqualTo: cleanCode)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw StateError('Không tìm thấy ví chung với mã mời "$cleanCode".');
    }

    final doc = query.docs.first;
    final wallet = SharedWalletModel.fromDoc(doc);
    if (!wallet.memberUids.contains(uid)) {
      await doc.reference.update({
        'memberUids': FieldValue.arrayUnion([uid]),
        'members.$uid': SharedWalletMember(
          uid: uid,
          displayName: displayName,
          email: email,
          role: 'member',
        ).toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return wallet;
  }

  /// Ghi khoản Đóng quỹ (`contribute`) hoặc Chi chung (`expense`) nguyên tử bằng `WriteBatch`.
  Future<void> addSharedTransaction({
    required String walletId,
    required SharedTransactionModel tx,
  }) async {
    final batch = _db.batch();
    batch.set(_txsCol(walletId).doc(tx.id), tx.toMap());

    final balanceDelta = tx.isContribute ? tx.amount : -tx.amount;
    final updatePayload = <String, dynamic>{
      'currentBalance': FieldValue.increment(balanceDelta),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (tx.isContribute) {
      updatePayload['totalContributed'] = FieldValue.increment(tx.amount);
      updatePayload['members.${tx.createdByUid}.totalContributed'] =
          FieldValue.increment(tx.amount);
    } else {
      updatePayload['totalSpent'] = FieldValue.increment(tx.amount);
      updatePayload['members.${tx.createdByUid}.totalSpent'] =
          FieldValue.increment(tx.amount);
    }

    batch.update(_walletsCol.doc(walletId), updatePayload);
    await batch.commit();
  }

  Future<void> deleteSharedTransaction({
    required String walletId,
    required SharedTransactionModel tx,
  }) async {
    final batch = _db.batch();
    batch.delete(_txsCol(walletId).doc(tx.id));

    final balanceDelta = tx.isContribute ? -tx.amount : tx.amount;
    final updatePayload = <String, dynamic>{
      'currentBalance': FieldValue.increment(balanceDelta),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (tx.isContribute) {
      updatePayload['totalContributed'] = FieldValue.increment(-tx.amount);
      updatePayload['members.${tx.createdByUid}.totalContributed'] =
          FieldValue.increment(-tx.amount);
    } else {
      updatePayload['totalSpent'] = FieldValue.increment(-tx.amount);
      updatePayload['members.${tx.createdByUid}.totalSpent'] =
          FieldValue.increment(-tx.amount);
    }

    batch.update(_walletsCol.doc(walletId), updatePayload);
    await batch.commit();
  }

  Future<void> leaveSharedWallet({
    required String walletId,
    required String uid,
  }) async {
    await _walletsCol.doc(walletId).update({
      'memberUids': FieldValue.arrayRemove([uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
