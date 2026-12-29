import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/monthly_summary_model.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/features/transactions/domain/transaction_delta_calculator.dart';

class TransactionRepository {
  TransactionRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<List<TransactionModel>> watchByYearMonth(
    String uid,
    String yearMonth, {
    int limit = 500,
  }) {
    return FirestorePaths.transactions(uid)
        .where('yearMonth', isEqualTo: yearMonth)
        .orderBy('transactionDate', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map(TransactionModel.fromDoc).toList());
  }

  Stream<List<TransactionModel>> watchByDateRange(
    String uid,
    DateTime start,
    DateTime end, {
    int limit = 1000,
  }) {
    final normalizedStart = DateTime(start.year, start.month, start.day);
    final normalizedEnd = DateTime(
      end.year,
      end.month,
      end.day,
      23,
      59,
      59,
      999,
    );
    return FirestorePaths.transactions(uid)
        .where(
          'transactionDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(normalizedStart),
        )
        .where(
          'transactionDate',
          isLessThanOrEqualTo: Timestamp.fromDate(normalizedEnd),
        )
        .orderBy('transactionDate', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map(TransactionModel.fromDoc).toList());
  }

  Stream<List<TransactionModel>> watchRecent(String uid, {int limit = 5}) {
    return FirestorePaths.transactions(uid)
        .orderBy('transactionDate', descending: true)
        .limit(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map(TransactionModel.fromDoc).toList());
  }

  Stream<MonthlySummaryModel> watchMonthlySummary(
    String uid,
    String yearMonth,
  ) {
    return FirestorePaths.monthlySummaryDoc(uid, yearMonth)
        .snapshots()
        .map(MonthlySummaryModel.fromDoc);
  }

  Stream<List<MonthlySummaryModel>> watchRecentMonthlySummaries(
    String uid,
    List<String> yearMonths,
  ) {
    if (yearMonths.isEmpty) return Stream.value(const []);
    return FirestorePaths.monthlySummaries(uid)
        .where(FieldPath.documentId, whereIn: yearMonths)
        .snapshots()
        .map((snap) {
          final byId = {
            for (final doc in snap.docs)
              doc.id: MonthlySummaryModel.fromDoc(doc),
          };
          return yearMonths
              .map((ym) => byId[ym] ?? MonthlySummaryModel.empty(ym))
              .toList();
        });
  }

  void addTransactionToBatch(String uid, WriteBatch batch, TransactionModel tx) {
    batch.set(
      FirestorePaths.transactionDoc(uid, tx.id),
      tx.toMap(isNew: true),
    );
    _applyBatchDelta(uid, batch, TransactionDeltaCalculator.forCreate(tx));
  }

  Future<void> addTransaction(String uid, TransactionModel tx) async {
    final batch = _db.batch();
    addTransactionToBatch(uid, batch, tx);
    await batch.commit();
  }

  Future<void> updateTransaction(
    String uid,
    TransactionModel oldTx,
    TransactionModel newTx,
  ) async {
    final batch = _db.batch();
    batch.set(
      FirestorePaths.transactionDoc(uid, newTx.id),
      newTx.toMap(isNew: false),
      SetOptions(merge: true),
    );
    _applyBatchDelta(
      uid,
      batch,
      TransactionDeltaCalculator.forUpdate(oldTx, newTx),
    );
    await batch.commit();
  }

  Future<void> deleteTransaction(String uid, TransactionModel tx) async {
    final batch = _db.batch();
    batch.delete(FirestorePaths.transactionDoc(uid, tx.id));
    _applyBatchDelta(uid, batch, TransactionDeltaCalculator.forDelete(tx));
    await batch.commit();
  }

  /// Khôi phục giao dịch vừa xóa (Undo trong 5 giây).
  Future<void> restoreTransaction(String uid, TransactionModel tx) async {
    await addTransaction(uid, tx);
  }

  void _applyBatchDelta(
    String uid,
    WriteBatch batch,
    TransactionBatchDelta delta,
  ) {
    for (final entry in delta.walletDeltas.entries) {
      batch.update(FirestorePaths.walletDoc(uid, entry.key), {
        'currentBalance': FieldValue.increment(entry.value),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    for (final entry in delta.summaryDeltas.entries) {
      final ym = entry.key;
      final s = entry.value;
      final payload = <String, dynamic>{
        'yearMonth': ym,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (s.incomeDelta != 0) {
        payload['totalIncome'] = FieldValue.increment(s.incomeDelta);
      }
      if (s.expenseDelta != 0) {
        payload['totalExpense'] = FieldValue.increment(s.expenseDelta);
      }
      if (s.txCountDelta != 0) {
        payload['txCount'] = FieldValue.increment(s.txCountDelta);
      }
      if (s.expenseByCategoryDelta.isNotEmpty) {
        payload['expenseByCategory'] = {
          for (final c in s.expenseByCategoryDelta.entries)
            c.key: FieldValue.increment(c.value),
        };
      }
      if (s.incomeByCategoryDelta.isNotEmpty) {
        payload['incomeByCategory'] = {
          for (final c in s.incomeByCategoryDelta.entries)
            c.key: FieldValue.increment(c.value),
        };
      }
      batch.set(
        FirestorePaths.monthlySummaryDoc(uid, ym),
        payload,
        SetOptions(merge: true),
      );
    }
  }

  /// Xuất toàn bộ giao dịch sang chuỗi CSV (kèm UTF-8 BOM để mở tiếng Việt chuẩn trên Excel).
  Future<String> exportToCsv(
    String uid, {
    required Map<String, WalletModel> walletsMap,
    required Map<String, CategoryModel> categoriesMap,
  }) async {
    final snap = await FirestorePaths.transactions(uid)
        .orderBy('transactionDate', descending: true)
        .get();
    final txs = snap.docs.map(TransactionModel.fromDoc).toList();

    String esc(String value) {
      final clean = value.replaceAll('"', '""');
      return '"$clean"';
    }

    final buffer = StringBuffer('\uFEFF');
    buffer.writeln('Ngay,Loai,SoTien(VND),DanhMuc,ViNguon,ViDich,GhiChu,Nhan');
    for (final tx in txs) {
      final typeLabel = switch (tx.type) {
        'income' => 'Thu nhap',
        'expense' => 'Chi tieu',
        _ => 'Chuyen khoan',
      };
      final catName =
          tx.categoryId != null ? (categoriesMap[tx.categoryId]?.name ?? '') : '';
      final wName = walletsMap[tx.walletId]?.name ?? tx.walletId;
      final toName =
          tx.toWalletId != null ? (walletsMap[tx.toWalletId]?.name ?? '') : '';
      final dateStr = DateRangeHelper.formatDateTimeShort(tx.transactionDate);

      buffer.writeln([
        esc(dateStr),
        esc(typeLabel),
        tx.amount.toString(),
        esc(catName),
        esc(wName),
        esc(toName),
        esc(tx.note),
        esc(tx.tags.join('; ')),
      ].join(','));
    }
    return buffer.toString();
  }
}
