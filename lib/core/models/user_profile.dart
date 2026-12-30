import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/core/models/reminder_preferences.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    this.displayName,
    this.email,
    this.photoUrl,
    this.currency = 'VND',
    this.firstDayOfMonth = 1,
    this.themeMode = 'system',
    this.hideBalance = false,
    this.defaultWalletId,
    this.isSeeded = false,
    this.reminderPreferences = const ReminderPreferences(),
  });

  final String uid;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final String currency;
  final int firstDayOfMonth;
  final String themeMode;
  final bool hideBalance;
  final String? defaultWalletId;
  final bool isSeeded;
  final ReminderPreferences reminderPreferences;

  ThemeMode get flutterThemeMode => switch (themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final rawReminders = data['reminderPreferences'];
    return UserProfile(
      uid: doc.id,
      displayName: data['displayName'] as String?,
      email: data['email'] as String?,
      photoUrl: data['photoUrl'] as String?,
      currency: (data['currency'] as String?) ?? 'VND',
      firstDayOfMonth: ((data['firstDayOfMonth'] as num?)?.toInt() ?? 1).clamp(
        1,
        28,
      ),
      themeMode: (data['themeMode'] as String?) ?? 'system',
      hideBalance: (data['hideBalance'] as bool?) ?? false,
      defaultWalletId: data['defaultWalletId'] as String?,
      isSeeded: (data['isSeeded'] as bool?) ?? false,
      reminderPreferences: ReminderPreferences.fromMap(
        rawReminders is Map<String, dynamic> ? rawReminders : null,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        'displayName': displayName,
        'email': email,
        'photoUrl': photoUrl,
        'currency': currency,
        'firstDayOfMonth': firstDayOfMonth,
        'themeMode': themeMode,
        'hideBalance': hideBalance,
        'defaultWalletId': defaultWalletId,
        'isSeeded': isSeeded,
        'reminderPreferences': reminderPreferences.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
