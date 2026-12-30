import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/firebase/seed_service.dart';
import 'package:quanlychitieu_app/core/models/reminder_preferences.dart';
import 'package:quanlychitieu_app/core/models/user_profile.dart';

class AuthRepository {
  AuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Stream<UserProfile?> watchUserProfile(String uid) {
    return FirestorePaths.userDoc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserProfile.fromDoc(doc);
    });
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (cred.user != null) {
      await SeedService.ensureUserSeeded(cred.user!);
    }
    return cred;
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (cred.user != null) {
      await cred.user!.updateDisplayName(displayName.trim());
      await cred.user!.reload();
      await SeedService.ensureUserSeeded(_auth.currentUser ?? cred.user!);
    }
    return cred;
  }

  Future<UserCredential> signInAnonymously() async {
    final cred = await _auth.signInAnonymously();
    if (cred.user != null) {
      await SeedService.ensureUserSeeded(cred.user!);
    }
    return cred;
  }

  /// Liên kết tài khoản Dùng thử (`Anonymous`) sang Email/Mật khẩu để giữ nguyên dữ liệu.
  Future<void> linkAnonymousWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Chưa đăng nhập');

    final credential = EmailAuthProvider.credential(
      email: email.trim(),
      password: password,
    );
    await user.linkWithCredential(credential);
    await user.updateDisplayName(displayName.trim());
    await FirestorePaths.userDoc(user.uid).set(
      {
        'displayName': displayName.trim(),
        'email': email.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateSettings(
    String uid, {
    String? themeMode,
    bool? hideBalance,
    int? firstDayOfMonth,
    String? defaultWalletId,
  }) async {
    await FirestorePaths.userDoc(uid).set(
      {
        'themeMode': ?themeMode,
        'hideBalance': ?hideBalance,
        if (firstDayOfMonth != null)
          'firstDayOfMonth': firstDayOfMonth.clamp(1, 28),
        'defaultWalletId': ?defaultWalletId,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateReminderPreferences(
    String uid,
    ReminderPreferences prefs,
  ) async {
    await FirestorePaths.userDoc(uid).set(
      {
        'reminderPreferences': prefs.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  static String mapAuthError(Object error) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-email' => 'Địa chỉ email không hợp lệ.',
        'user-disabled' => 'Tài khoản này đã bị vô hiệu hóa.',
        'user-not-found' || 'invalid-credential' || 'wrong-password' =>
          'Email hoặc mật khẩu không đúng.',
        'email-already-in-use' || 'credential-already-in-use' =>
          'Email này đã được sử dụng cho một tài khoản khác.',
        'weak-password' => 'Mật khẩu quá yếu (cần ít nhất 6 ký tự).',
        'operation-not-allowed' =>
          'Phương thức đăng nhập này chưa được bật trên Firebase Console (Authentication).',
        'network-request-failed' =>
          'Không có kết nối mạng. Vui lòng kiểm tra Internet.',
        'too-many-requests' =>
          'Quá nhiều yêu cầu. Vui lòng thử lại sau ít phút.',
        _ => error.message ?? 'Lỗi xác thực (${error.code}).',
      };
    }
    return error.toString();
  }
}
