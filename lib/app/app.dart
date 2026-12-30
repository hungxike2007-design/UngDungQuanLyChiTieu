import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/router.dart';
import 'package:quanlychitieu_app/app/theme/app_theme.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/features/reminders/data/reminder_service.dart';

class QuanLyChiTieuApp extends ConsumerStatefulWidget {
  const QuanLyChiTieuApp({super.key});

  @override
  ConsumerState<QuanLyChiTieuApp> createState() => _QuanLyChiTieuAppState();
}

class _QuanLyChiTieuAppState extends ConsumerState<QuanLyChiTieuApp> {
  @override
  void initState() {
    super.initState();
    ReminderService.instance.setOnTapHandler((payload) {
      final router = ref.read(appRouterProvider);
      switch (payload) {
        case 'recurring':
          router.push('/recurring');
        case 'wallets':
          router.push('/wallets');
        default:
          router.go('/home');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(effectiveThemeModeProvider);
    // Tự động đồng bộ lịch nhắc nhở theo dữ liệu Firestore realtime
    ref.watch(reminderSyncProvider);

    return MaterialApp.router(
      title: 'Quản Lý Chi Tiêu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
