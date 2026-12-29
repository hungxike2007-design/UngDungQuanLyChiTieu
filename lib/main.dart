import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quanlychitieu_app/app/app.dart';
import 'package:quanlychitieu_app/core/firebase/firebase_initializer.dart';
import 'package:quanlychitieu_app/core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi_VN');
  await FirebaseInitializer.init();
  await NotificationService.init();
  runApp(const ProviderScope(child: QuanLyChiTieuApp()));
}
