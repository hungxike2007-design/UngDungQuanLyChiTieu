import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/router.dart';
import 'package:quanlychitieu_app/app/theme/app_theme.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';

class QuanLyChiTieuApp extends ConsumerWidget {
  const QuanLyChiTieuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(effectiveThemeModeProvider);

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
