import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';

class WalletRepository {
  WalletRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<WalletModel>> watchWallets(String uid) {
    return FirestorePaths.wallets(uid)
        .orderBy('sortOrder')
        .snapshots()
        .map((snap) => snap.docs.map(WalletModel.fromDoc).toList());
  }

  Future<void> createWallet(String uid, WalletModel wallet) async {
    await FirestorePaths.walletDoc(uid, wallet.id).set(
      wallet.toMap(isNew: true),
    );
  }

  Future<void> updateWallet(String uid, WalletModel wallet) async {
    await FirestorePaths.walletDoc(uid, wallet.id).set(
      wallet.toMap(isNew: false),
      SetOptions(merge: true),
    );
  }

  Future<void> setArchived(String uid, String walletId, bool archived) async {
    await FirestorePaths.walletDoc(uid, walletId).update({
      'isArchived': archived,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Đối soát & tính lại toàn bộ `wallets.currentBalance` và `monthly_summaries`
  /// từ `initialBalance` + danh sách `transactions`.
  Future<int> reconcileAllBalances(String uid) async {
    final walletsSnap = await FirestorePaths.wallets(uid).get();
    final txSnap = await FirestorePaths.transactions(uid).get();
    final summariesSnap = await FirestorePaths.monthlySummaries(uid).get();

    final wallets = walletsSnap.docs.map(WalletModel.fromDoc).toList();
    final txs = txSnap.docs.map(TransactionModel.fromDoc).toList();

    final balanceByWallet = {
      for (final w in wallets) w.id: w.initialBalance,
    };

    final incomeByMonth = <String, int>{};
    final expenseByMonth = <String, int>{};
    final countByMonth = <String, int>{};
    final expCatByMonth = <String, Map<String, int>>{};
    final incCatByMonth = <String, Map<String, int>>{};

    for (final tx in txs) {
      if (tx.isExpense) {
        balanceByWallet[tx.walletId] =
            (balanceByWallet[tx.walletId] ?? 0) - tx.amount;
        expenseByMonth[tx.yearMonth] =
            (expenseByMonth[tx.yearMonth] ?? 0) + tx.amount;
        countByMonth[tx.yearMonth] = (countByMonth[tx.yearMonth] ?? 0) + 1;
        if (tx.categoryId != null && tx.categoryId!.isNotEmpty) {
          final map = expCatByMonth.putIfAbsent(tx.yearMonth, () => {});
          map[tx.categoryId!] = (map[tx.categoryId!] ?? 0) + tx.amount;
        }
      } else if (tx.isIncome) {
        balanceByWallet[tx.walletId] =
            (balanceByWallet[tx.walletId] ?? 0) + tx.amount;
        incomeByMonth[tx.yearMonth] =
            (incomeByMonth[tx.yearMonth] ?? 0) + tx.amount;
        countByMonth[tx.yearMonth] = (countByMonth[tx.yearMonth] ?? 0) + 1;
        if (tx.categoryId != null && tx.categoryId!.isNotEmpty) {
          final map = incCatByMonth.putIfAbsent(tx.yearMonth, () => {});
          map[tx.categoryId!] = (map[tx.categoryId!] ?? 0) + tx.amount;
        }
      } else if (tx.isTransfer) {
        balanceByWallet[tx.walletId] =
            (balanceByWallet[tx.walletId] ?? 0) - tx.amount;
        if (tx.toWalletId != null && tx.toWalletId!.isNotEmpty) {
          balanceByWallet[tx.toWalletId!] =
              (balanceByWallet[tx.toWalletId!] ?? 0) + tx.amount;
        }
        countByMonth[tx.yearMonth] = (countByMonth[tx.yearMonth] ?? 0) + 1;
      }
    }

    const maxBatchOps = 450;
    var batch = _db.batch();
    var opCount = 0;

    Future<void> commitIfFull() async {
      if (opCount >= maxBatchOps) {
        await batch.commit();
        batch = _db.batch();
        opCount = 0;
      }
    }

    for (final w in wallets) {
      batch.update(FirestorePaths.walletDoc(uid, w.id), {
        'currentBalance': balanceByWallet[w.id] ?? w.initialBalance,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      opCount++;
      await commitIfFull();
    }

    final allMonths = <String>{
      ...summariesSnap.docs.map((d) => d.id),
      ...countByMonth.keys,
    };

    for (final ym in allMonths) {
      batch.set(FirestorePaths.monthlySummaryDoc(uid, ym), {
        'yearMonth': ym,
        'totalIncome': incomeByMonth[ym] ?? 0,
        'totalExpense': expenseByMonth[ym] ?? 0,
        'txCount': countByMonth[ym] ?? 0,
        'expenseByCategory': expCatByMonth[ym] ?? <String, int>{},
        'incomeByCategory': incCatByMonth[ym] ?? <String, int>{},
        'updatedAt': FieldValue.serverTimestamp(),
      });
      opCount++;
      await commitIfFull();
    }

    if (opCount > 0) {
      await batch.commit();
    }
    return txs.length;
  }
}
