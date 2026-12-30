import 'package:quanlychitieu_app/features/shared_wallets/domain/shared_wallet_model.dart';

/// Đề xuất thanh toán tối giản để chia đều chi phí chung giữa các thành viên.
class SettlementTransfer {
  const SettlementTransfer({
    required this.fromUid,
    required this.fromName,
    required this.toUid,
    required this.toName,
    required this.amount,
  });

  final String fromUid;
  final String fromName;
  final String toUid;
  final String toName;
  final int amount;
}

/// Bộ tính chia đều & quyết toán tối thiểu cho Ví chung (thuần Dart, 100% unit-testable).
abstract final class SharedWalletSettlementCalculator {
  /// Tính số tiền mỗi người nên đóng góp công bằng theo `totalContributed` của từng thành viên,
  /// rồi tìm danh sách chuyển khoản tối thiểu để cân bằng.
  static List<SettlementTransfer> computeEqualContributionSettlements(
    List<SharedWalletMember> members,
  ) {
    if (members.length < 2) return const [];

    final totalContributed = members.fold<int>(
      0,
      (sum, m) => sum + m.totalContributed,
    );
    if (totalContributed <= 0) return const [];

    final equalShare = totalContributed ~/ members.length;

    final debtors = <({String uid, String name, int owe})>[];
    final creditors = <({String uid, String name, int receive})>[];

    for (final m in members) {
      final diff = m.totalContributed - equalShare;
      if (diff < -100) {
        debtors.add((uid: m.uid, name: m.displayName, owe: -diff));
      } else if (diff > 100) {
        creditors.add((uid: m.uid, name: m.displayName, receive: diff));
      }
    }

    debtors.sort((a, b) => b.owe.compareTo(a.owe));
    creditors.sort((a, b) => b.receive.compareTo(a.receive));

    final transfers = <SettlementTransfer>[];
    var i = 0;
    var j = 0;
    var remainingOwe = debtors.isNotEmpty ? debtors[0].owe : 0;
    var remainingReceive = creditors.isNotEmpty ? creditors[0].receive : 0;

    while (i < debtors.length && j < creditors.length) {
      final transfer = remainingOwe < remainingReceive
          ? remainingOwe
          : remainingReceive;
      if (transfer > 0) {
        transfers.add(
          SettlementTransfer(
            fromUid: debtors[i].uid,
            fromName: debtors[i].name,
            toUid: creditors[j].uid,
            toName: creditors[j].name,
            amount: transfer,
          ),
        );
      }
      remainingOwe -= transfer;
      remainingReceive -= transfer;

      if (remainingOwe == 0) {
        i++;
        if (i < debtors.length) remainingOwe = debtors[i].owe;
      }
      if (remainingReceive == 0) {
        j++;
        if (j < creditors.length) remainingReceive = creditors[j].receive;
      }
    }

    return transfers;
  }
}
