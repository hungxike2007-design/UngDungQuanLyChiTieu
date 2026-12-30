import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/services/notification_service.dart';
import 'package:quanlychitieu_app/features/auth/data/auth_repository.dart';
import 'package:share_plus/share_plus.dart';

class PlanSettingsScreen extends ConsumerStatefulWidget {
  const PlanSettingsScreen({super.key});

  @override
  ConsumerState<PlanSettingsScreen> createState() => _PlanSettingsScreenState();
}

class _PlanSettingsScreenState extends ConsumerState<PlanSettingsScreen> {
  bool _isWorking = false;
  bool _dailyReminderEnabled = false;

  Future<void> _reconcileBalances() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    setState(() => _isWorking = true);
    try {
      final count = await ref
          .read(walletRepositoryProvider)
          .reconcileAllBalances(uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đã đối soát lại số dư và báo cáo từ $count giao dịch thành công!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi đối soát: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _exportCsv() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    setState(() => _isWorking = true);
    try {
      final csvContent = await ref.read(transactionRepositoryProvider).exportToCsv(
            uid,
            walletsMap: ref.read(walletsMapProvider),
            categoriesMap: ref.read(categoriesMapProvider),
          );
      final bytes = Uint8List.fromList(utf8.encode(csvContent));
      final file = XFile.fromData(
        bytes,
        mimeType: 'text/csv',
        name: 'bao_cao_chi_tieu.csv',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          subject: 'Báo cáo Quản lý Chi tiêu (CSV)',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể xuất CSV: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _openUpgradeGuestDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Liên kết tài khoản Email'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Bảo vệ toàn bộ dữ liệu dùng thử hiện tại bằng tài khoản Email & Mật khẩu.',
              ),
              const SizedBox(height: 12),
              if (errorMsg != null) ...[
                Text(
                  errorMsg!,
                  style: TextStyle(
                    color: context.appColors.expense,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên hiển thị'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mật khẩu (>= 6 ký tự)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đóng'),
            ),
            FilledButton(
              onPressed: () async {
                final email = emailCtrl.text.trim();
                final password = passCtrl.text;
                final gmailRegex = RegExp(
                  r'^[a-zA-Z0-9._%+-]+@gmail\.com$',
                  caseSensitive: false,
                );
                if (!gmailRegex.hasMatch(email)) {
                  setDialogState(
                    () => errorMsg =
                        'Email phải đúng định dạng @gmail.com (vd: ten@gmail.com)',
                  );
                  return;
                }
                if (password.length < 6) {
                  setDialogState(
                    () => errorMsg = 'Mật khẩu tối thiểu 6 ký tự.',
                  );
                  return;
                }
                try {
                  await ref.read(authRepositoryProvider).linkAnonymousWithEmail(
                        email: email,
                        password: password,
                        displayName: nameCtrl.text.trim().isEmpty
                            ? 'Người dùng'
                            : nameCtrl.text,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã liên kết tài khoản thành công!'),
                      ),
                    );
                  }
                } catch (e) {
                  setDialogState(
                    () => errorMsg = AuthRepository.mapAuthError(e),
                  );
                }
              },
              child: const Text('Liên kết'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
  }

  Future<void> _pickBillingStartDay(int currentDay) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Ngày bắt đầu chu kỳ lương'),
        children: [
          SizedBox(
            width: 300,
            height: 320,
            child: ListView.builder(
              itemCount: 28,
              itemBuilder: (_, i) {
                final day = i + 1;
                return ListTile(
                  title: Text('Ngày $day hằng tháng'),
                  trailing: day == currentDay
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.pop(ctx, day),
                );
              },
            ),
          ),
        ],
      ),
    );
    if (picked != null) {
      await ref
          .read(authRepositoryProvider)
          .updateSettings(uid, firstDayOfMonth: picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final authUser = ref.watch(authStateProvider).value;
    final profile = ref.watch(userProfileProvider).value;
    final uid = ref.watch(currentUidProvider);
    final themeMode = ref.watch(effectiveThemeModeProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final isGuest = authUser?.isAnonymous ?? false;
    final firstDay = profile?.firstDayOfMonth ?? 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Kế hoạch & Cài đặt')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // Profile Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: theme.colorScheme.primary
                                .withValues(alpha: 0.14),
                            child: Icon(
                              Icons.person_rounded,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile?.displayName ??
                                      (isGuest ? 'Khách dùng thử' : 'Người dùng'),
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  authUser?.email ??
                                      'Chế độ dùng thử (Firebase Anonymous)',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.cloud_done_rounded,
                            color: colors.income,
                            size: 22,
                          ),
                        ],
                      ),
                      if (isGuest) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: _openUpgradeGuestDialog,
                            icon: const Icon(
                              Icons.verified_user_outlined,
                              size: 18,
                            ),
                            label: const Text('Liên kết Email để lưu dữ liệu lâu dài'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Finance section
              Text('Quản lý Tài chính', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    _NavTile(
                      icon: Icons.track_changes_rounded,
                      color: const Color(0xFF1E40AF),
                      title: 'Ngân sách chi tiêu',
                      subtitle: 'Hạn mức tháng & cảnh báo 3 ngưỡng',
                      onTap: () => context.push('/budgets'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.account_balance_wallet_outlined,
                      color: const Color(0xFF059669),
                      title: 'Ví & Tài khoản',
                      subtitle: 'Tiền mặt, ngân hàng, ví điện tử, thẻ tín dụng',
                      onTap: () => context.push('/wallets'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.grid_view_rounded,
                      color: const Color(0xFFEA580C),
                      title: 'Danh mục Thu – Chi',
                      subtitle: 'Tùy chỉnh biểu tượng, màu sắc, lưu trữ',
                      onTap: () => context.push('/categories'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.repeat_rounded,
                      color: const Color(0xFF7C3AED),
                      title: 'Giao dịch định kỳ',
                      subtitle: 'Tiền nhà, hóa đơn, lương tháng ghi nhanh 1 chạm',
                      onTap: () => context.push('/recurring'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.bolt_rounded,
                      color: const Color(0xFFF59E0B),
                      title: 'Mẫu chi tiêu nhanh',
                      subtitle: 'Ghi nhanh 1 chạm cho cà phê, ăn trưa, đổ xăng',
                      onTap: () => context.push('/quick-templates'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.savings_outlined,
                      color: const Color(0xFF0284C7),
                      title: 'Mục tiêu tiết kiệm',
                      subtitle: 'Quỹ dự phòng, du lịch, mua sắm lớn',
                      onTap: () => context.push('/goals'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.handshake_outlined,
                      color: const Color(0xFFD97706),
                      title: 'Sổ nợ & Cho vay',
                      subtitle: 'Theo dõi cho vay, đi vay & tất toán vào ví',
                      onTap: () => context.push('/debts'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.groups_rounded,
                      color: const Color(0xFF0D9488),
                      title: 'Ví chung Gia đình & Nhóm',
                      subtitle: 'Quỹ chung realtime, mã mời 6 ký tự & chia đều',
                      onTap: () => context.push('/shared-wallets'),
                    ),
                    const Divider(indent: 62),
                    _NavTile(
                      icon: Icons.notifications_active_outlined,
                      color: const Color(0xFFDC2626),
                      title: 'Nhắc nhở thông minh',
                      subtitle: 'Nhắc ghi chép 21:00, hóa đơn định kỳ & thẻ tín dụng',
                      onTap: () => context.push('/reminders'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Preferences section
              Text('Giao diện & Chu kỳ', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chế độ hiển thị',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              segments: const [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  label: Text('Hệ thống'),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  label: Text('Sáng'),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  label: Text('Tối'),
                                ),
                              ],
                              selected: {themeMode},
                              onSelectionChanged: (v) {
                                final chosen = v.first;
                                ref
                                    .read(themeModeOverrideProvider.notifier)
                                    .set(chosen);
                                if (uid != null) {
                                  final str = switch (chosen) {
                                    ThemeMode.light => 'light',
                                    ThemeMode.dark => 'dark',
                                    ThemeMode.system => 'system',
                                  };
                                  ref
                                      .read(authRepositoryProvider)
                                      .updateSettings(uid, themeMode: str);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: const Icon(Icons.visibility_off_outlined),
                      title: const Text('Chế độ ẩn số dư (Privacy Mode)'),
                      subtitle: const Text('Che số tiền khi dùng nơi công cộng'),
                      value: hideBalance,
                      onChanged: (v) {
                        ref.read(privacyModeOverrideProvider.notifier).set(v);
                        if (uid != null) {
                          ref
                              .read(authRepositoryProvider)
                              .updateSettings(uid, hideBalance: v);
                        }
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.event_available_rounded),
                      title: const Text('Ngày bắt đầu chu kỳ lương'),
                      subtitle: Text('Ngày $firstDay hằng tháng'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickBillingStartDay(firstDay),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_outlined),
                      title: const Text('Nhắc ghi chép hằng ngày (20:00)'),
                      subtitle: const Text('Gửi thông báo nhắc nhập chi tiêu cuối ngày'),
                      value: _dailyReminderEnabled,
                      onChanged: (v) async {
                        if (v) {
                          final granted =
                              await NotificationService.requestPermission();
                          if (!granted) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Vui lòng cấp quyền thông báo cho ứng dụng.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }
                          await NotificationService.scheduleDailyReminder();
                        } else {
                          await NotificationService.cancelDailyReminder();
                        }
                        if (mounted) {
                          setState(() => _dailyReminderEnabled = v);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Tools & Data
              Text('Dữ liệu & Bảo trì', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.sync_rounded),
                      title: const Text('Đối soát lại số dư & báo cáo'),
                      subtitle: const Text(
                        'Tính lại chính xác số dư ví và tổng hợp tháng từ lịch sử',
                      ),
                      trailing: _isWorking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: _isWorking ? null : _reconcileBalances,
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.ios_share_rounded),
                      title: const Text('Xuất dữ liệu CSV'),
                      subtitle: const Text('Chia sẻ hoặc mở bằng Excel'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _isWorking ? null : _exportCsv,
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: Icon(
                        Icons.logout_rounded,
                        color: colors.expense,
                      ),
                      title: Text(
                        'Đăng xuất',
                        style: TextStyle(color: colors.expense),
                      ),
                      onTap: () => ref.read(authRepositoryProvider).signOut(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded, size: 18),
      onTap: onTap,
    );
  }
}
