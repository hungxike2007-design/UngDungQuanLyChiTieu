import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';

/// Khởi tạo dữ liệu mặc định chuẩn Việt Nam (3 ví + 12 danh mục chi + 5 danh mục thu)
/// trong 1 WriteBatch duy nhất cho người dùng mới.
abstract final class SeedService {
  static Future<void> ensureUserSeeded(User user) async {
    final userRef = FirestorePaths.userDoc(user.uid);
    final snapshot = await userRef.get();

    if (snapshot.exists && (snapshot.data()?['isSeeded'] == true)) {
      return;
    }

    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    // 3 ví mặc định
    final defaultWallets = [
      const WalletModel(
        id: 'wallet_cash',
        name: 'Tiền mặt',
        type: 'cash',
        initialBalance: 0,
        currentBalance: 0,
        iconKey: 'money',
        colorHex: '#059669',
        includeInTotal: true,
        sortOrder: 0,
      ),
      const WalletModel(
        id: 'wallet_bank',
        name: 'Tài khoản ngân hàng',
        type: 'bank',
        initialBalance: 0,
        currentBalance: 0,
        iconKey: 'bank',
        colorHex: '#1E40AF',
        includeInTotal: true,
        sortOrder: 1,
      ),
      const WalletModel(
        id: 'wallet_ewallet',
        name: 'Ví điện tử',
        type: 'ewallet',
        initialBalance: 0,
        currentBalance: 0,
        iconKey: 'wallet',
        colorHex: '#7C3AED',
        includeInTotal: true,
        sortOrder: 2,
      ),
    ];

    for (final wallet in defaultWallets) {
      batch.set(
        FirestorePaths.walletDoc(user.uid, wallet.id),
        wallet.toMap(isNew: true),
      );
    }

    // 12 danh mục Chi tiêu mặc định
    final defaultExpenseCategories = [
      const CategoryModel(id: 'exp_food', name: 'Ăn uống', type: 'expense', iconKey: 'fork_knife', colorHex: '#EA580C', sortOrder: 0, isDefault: true),
      const CategoryModel(id: 'exp_coffee', name: 'Cà phê & Đồ uống', type: 'expense', iconKey: 'coffee', colorHex: '#92400E', sortOrder: 1, isDefault: true),
      const CategoryModel(id: 'exp_transport', name: 'Di chuyển & Xăng xe', type: 'expense', iconKey: 'car', colorHex: '#2563EB', sortOrder: 2, isDefault: true),
      const CategoryModel(id: 'exp_grocery', name: 'Chợ & Siêu thị', type: 'expense', iconKey: 'shopping_cart', colorHex: '#16A34A', sortOrder: 3, isDefault: true),
      const CategoryModel(id: 'exp_housing', name: 'Nhà ở & Thuê nhà', type: 'expense', iconKey: 'house', colorHex: '#0D9488', sortOrder: 4, isDefault: true),
      const CategoryModel(id: 'exp_bills', name: 'Hóa đơn & Tiện ích', type: 'expense', iconKey: 'lightning', colorHex: '#D97706', sortOrder: 5, isDefault: true),
      const CategoryModel(id: 'exp_shopping', name: 'Mua sắm', type: 'expense', iconKey: 'shopping_bag', colorHex: '#DB2777', sortOrder: 6, isDefault: true),
      const CategoryModel(id: 'exp_health', name: 'Sức khỏe', type: 'expense', iconKey: 'heartbeat', colorHex: '#DC2626', sortOrder: 7, isDefault: true),
      const CategoryModel(id: 'exp_education', name: 'Giáo dục', type: 'expense', iconKey: 'graduation_cap', colorHex: '#4F46E5', sortOrder: 8, isDefault: true),
      const CategoryModel(id: 'exp_entertainment', name: 'Giải trí', type: 'expense', iconKey: 'game_controller', colorHex: '#9333EA', sortOrder: 9, isDefault: true),
      const CategoryModel(id: 'exp_gifts', name: 'Hiếu hỉ & Quà tặng', type: 'expense', iconKey: 'gift', colorHex: '#E11D48', sortOrder: 10, isDefault: true),
      const CategoryModel(id: 'exp_other', name: 'Chi tiêu khác', type: 'expense', iconKey: 'dots_three_circle', colorHex: '#64748B', sortOrder: 11, isDefault: true),
    ];

    // 5 danh mục Thu nhập mặc định
    final defaultIncomeCategories = [
      const CategoryModel(id: 'inc_salary', name: 'Lương', type: 'income', iconKey: 'briefcase', colorHex: '#059669', sortOrder: 0, isDefault: true),
      const CategoryModel(id: 'inc_bonus', name: 'Thưởng & Hoa hồng', type: 'income', iconKey: 'trophy', colorHex: '#D97706', sortOrder: 1, isDefault: true),
      const CategoryModel(id: 'inc_business', name: 'Kinh doanh / Freelance', type: 'income', iconKey: 'storefront', colorHex: '#0284C7', sortOrder: 2, isDefault: true),
      const CategoryModel(id: 'inc_invest', name: 'Đầu tư & Lãi suất', type: 'income', iconKey: 'trend_up', colorHex: '#16A34A', sortOrder: 3, isDefault: true),
      const CategoryModel(id: 'inc_other', name: 'Thu nhập khác', type: 'income', iconKey: 'plus_circle', colorHex: '#64748B', sortOrder: 4, isDefault: true),
    ];

    for (final cat in [...defaultExpenseCategories, ...defaultIncomeCategories]) {
      batch.set(
        FirestorePaths.categoryDoc(user.uid, cat.id),
        cat.toMap(isNew: true),
      );
    }

    batch.set(
      userRef,
      {
        'displayName': user.displayName ?? (user.isAnonymous ? 'Khách dùng thử' : user.email?.split('@').first),
        'email': user.email,
        'photoUrl': user.photoURL,
        'currency': 'VND',
        'firstDayOfMonth': 1,
        'themeMode': 'system',
        'hideBalance': false,
        'defaultWalletId': 'wallet_cash',
        'isSeeded': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }
}
