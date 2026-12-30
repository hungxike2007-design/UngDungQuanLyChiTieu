import 'package:flutter_test/flutter_test.dart';
import 'package:quanlychitieu_app/features/shared_wallets/domain/shared_wallet_model.dart';
import 'package:quanlychitieu_app/features/shared_wallets/domain/shared_wallet_settlement_calculator.dart';

void main() {
  group('SharedWalletSettlementCalculator (#8 Shared Wallets)', () {
    test('computes minimum settlement transfers for 3 members', () {
      final members = [
        const SharedWalletMember(
          uid: 'u1',
          displayName: 'Hùng',
          totalContributed: 3000000,
        ),
        const SharedWalletMember(
          uid: 'u2',
          displayName: 'Lan',
          totalContributed: 0,
        ),
        const SharedWalletMember(
          uid: 'u3',
          displayName: 'Minh',
          totalContributed: 0,
        ),
      ];

      final settlements =
          SharedWalletSettlementCalculator.computeEqualContributionSettlements(
        members,
      );

      expect(settlements, hasLength(2));
      final totalTransferred = settlements.fold<int>(0, (s, t) => s + t.amount);
      expect(totalTransferred, 2000000);
      expect(settlements.every((t) => t.toUid == 'u1'), isTrue);
    });

    test('returns empty list when contributions are already equal', () {
      final members = [
        const SharedWalletMember(
          uid: 'u1',
          displayName: 'A',
          totalContributed: 1000000,
        ),
        const SharedWalletMember(
          uid: 'u2',
          displayName: 'B',
          totalContributed: 1000000,
        ),
      ];
      expect(
        SharedWalletSettlementCalculator.computeEqualContributionSettlements(
          members,
        ),
        isEmpty,
      );
    });
  });
}
