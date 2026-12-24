import 'package:quanlychitieu_app/core/models/transaction_model.dart';

/// Biến động tổng hợp tháng cần ghi nguyên tử lên `monthly_summaries/{yearMonth}`.
class MonthlySummaryDelta {
  MonthlySummaryDelta({
    this.incomeDelta = 0,
    this.expenseDelta = 0,
    this.txCountDelta = 0,
    Map<String, int>? expenseByCategoryDelta,
    Map<String, int>? incomeByCategoryDelta,
  })  : expenseByCategoryDelta = expenseByCategoryDelta ?? {},
        incomeByCategoryDelta = incomeByCategoryDelta ?? {};

  int incomeDelta;
  int expenseDelta;
  int txCountDelta;
  final Map<String, int> expenseByCategoryDelta;
  final Map<String, int> incomeByCategoryDelta;

  bool get isEmpty =>
      incomeDelta == 0 &&
      expenseDelta == 0 &&
      txCountDelta == 0 &&
      expenseByCategoryDelta.values.every((v) => v == 0) &&
      incomeByCategoryDelta.values.every((v) => v == 0);
}

/// Tập delta đầy đủ cho 1 thao tác Thêm / Sửa / Xóa giao dịch.
class TransactionBatchDelta {
  TransactionBatchDelta({
    required this.walletDeltas,
    required this.summaryDeltas,
  });

  /// `walletId -> delta VND`
  final Map<String, int> walletDeltas;

  /// `yearMonth -> MonthlySummaryDelta`
  final Map<String, MonthlySummaryDelta> summaryDeltas;
}

/// Bộ tính delta thuần Dart (100% unit-testable) cho mọi trường hợp giao dịch:
/// Thêm / Sửa (đổi số tiền, loại, ví, danh mục, tháng) / Xóa / Chuyển khoản.
abstract final class TransactionDeltaCalculator {
  static TransactionBatchDelta forCreate(TransactionModel tx) {
    final walletDeltas = <String, int>{};
    final summaryDeltas = <String, MonthlySummaryDelta>{};
    _apply(tx, sign: 1, walletDeltas: walletDeltas, summaryDeltas: summaryDeltas);
    return _cleanup(walletDeltas, summaryDeltas);
  }

  static TransactionBatchDelta forDelete(TransactionModel tx) {
    final walletDeltas = <String, int>{};
    final summaryDeltas = <String, MonthlySummaryDelta>{};
    _apply(tx, sign: -1, walletDeltas: walletDeltas, summaryDeltas: summaryDeltas);
    return _cleanup(walletDeltas, summaryDeltas);
  }

  static TransactionBatchDelta forUpdate(
    TransactionModel oldTx,
    TransactionModel newTx,
  ) {
    final walletDeltas = <String, int>{};
    final summaryDeltas = <String, MonthlySummaryDelta>{};
    // 1. Hoàn tác giao dịch cũ
    _apply(oldTx, sign: -1, walletDeltas: walletDeltas, summaryDeltas: summaryDeltas);
    // 2. Áp dụng giao dịch mới
    _apply(newTx, sign: 1, walletDeltas: walletDeltas, summaryDeltas: summaryDeltas);
    return _cleanup(walletDeltas, summaryDeltas);
  }

  static void _apply(
    TransactionModel tx, {
    required int sign,
    required Map<String, int> walletDeltas,
    required Map<String, MonthlySummaryDelta> summaryDeltas,
  }) {
    final signedAmount = tx.amount * sign;

    void addWallet(String walletId, int delta) {
      if (walletId.isEmpty || delta == 0) return;
      walletDeltas[walletId] = (walletDeltas[walletId] ?? 0) + delta;
    }

    if (tx.isExpense) {
      addWallet(tx.walletId, -signedAmount);
      final summary = summaryDeltas.putIfAbsent(
        tx.yearMonth,
        () => MonthlySummaryDelta(),
      );
      summary.expenseDelta += signedAmount;
      summary.txCountDelta += sign;
      if (tx.categoryId != null && tx.categoryId!.isNotEmpty) {
        summary.expenseByCategoryDelta[tx.categoryId!] =
            (summary.expenseByCategoryDelta[tx.categoryId!] ?? 0) + signedAmount;
      }
    } else if (tx.isIncome) {
      addWallet(tx.walletId, signedAmount);
      final summary = summaryDeltas.putIfAbsent(
        tx.yearMonth,
        () => MonthlySummaryDelta(),
      );
      summary.incomeDelta += signedAmount;
      summary.txCountDelta += sign;
      if (tx.categoryId != null && tx.categoryId!.isNotEmpty) {
        summary.incomeByCategoryDelta[tx.categoryId!] =
            (summary.incomeByCategoryDelta[tx.categoryId!] ?? 0) + signedAmount;
      }
    } else if (tx.isTransfer) {
      // Chuyển khoản nội bộ: giảm ví nguồn, tăng ví đích, KHÔNG đổi tổng thu/chi tháng.
      addWallet(tx.walletId, -signedAmount);
      if (tx.toWalletId != null && tx.toWalletId!.isNotEmpty) {
        addWallet(tx.toWalletId!, signedAmount);
      }
      final summary = summaryDeltas.putIfAbsent(
        tx.yearMonth,
        () => MonthlySummaryDelta(),
      );
      summary.txCountDelta += sign;
    }
  }

  static TransactionBatchDelta _cleanup(
    Map<String, int> walletDeltas,
    Map<String, MonthlySummaryDelta> summaryDeltas,
  ) {
    walletDeltas.removeWhere((_, v) => v == 0);
    for (final s in summaryDeltas.values) {
      s.expenseByCategoryDelta.removeWhere((_, v) => v == 0);
      s.incomeByCategoryDelta.removeWhere((_, v) => v == 0);
    }
    summaryDeltas.removeWhere((_, s) => s.isEmpty);
    return TransactionBatchDelta(
      walletDeltas: walletDeltas,
      summaryDeltas: summaryDeltas,
    );
  }
}
