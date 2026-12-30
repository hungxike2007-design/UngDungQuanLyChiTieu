import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/quick_template_model.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/features/transactions/data/transaction_repository.dart';
import 'package:uuid/uuid.dart';

class QuickTemplateRepository {
  QuickTemplateRepository({
    FirebaseFirestore? db,
    TransactionRepository? transactionRepository,
  }) : _db = db ?? FirebaseFirestore.instance,
       _txRepo = transactionRepository ?? TransactionRepository();

  static const _uuid = Uuid();

  final FirebaseFirestore _db;
  final TransactionRepository _txRepo;

  /// Theo dõi danh sách mẫu nhanh lưu trên `users/{uid}.quickTemplates`,
  /// tự động đẩy mẫu dùng nhiều lên đầu.
  Stream<List<QuickTemplateModel>> watchTemplates(String uid) {
    return FirestorePaths.userDoc(uid).snapshots().map((snap) {
      final raw = snap.data()?['quickTemplates'];
      if (raw is! Map) return const <QuickTemplateModel>[];

      final items = <QuickTemplateModel>[];
      for (final entry in raw.entries) {
        final key = entry.key;
        final val = entry.value;
        if (key is String && val is Map) {
          items.add(
            QuickTemplateModel.fromMap(
              key,
              Map<String, dynamic>.from(val),
            ),
          );
        }
      }

      items.sort((a, b) {
        final byUsage = b.usageCount.compareTo(a.usageCount);
        if (byUsage != 0) return byUsage;
        return a.title.compareTo(b.title);
      });
      return items;
    });
  }

  Future<void> saveTemplate(
    String uid,
    QuickTemplateModel template, {
    required bool isNew,
  }) async {
    await FirestorePaths.userDoc(uid).set({
      'quickTemplates': {template.id: template.toEmbeddedMap()},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteTemplate(String uid, String templateId) async {
    await deleteTemplates(uid, [templateId]);
  }

  /// Xóa nhiều mẫu chi tiêu nhanh cùng lúc trong 1 lần ghi nguyên tử.
  Future<void> deleteTemplates(String uid, Iterable<String> templateIds) async {
    final ids = templateIds.where((id) => id.isNotEmpty).toSet();
    if (ids.isEmpty) return;
    await FirestorePaths.userDoc(uid).update({
      for (final id in ids) 'quickTemplates.$id': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Ghi nhận ngay 1 giao dịch từ mẫu và tăng bộ đếm usageCount trong cùng 1 batch.
  Future<TransactionModel> recordOneTapTransaction(
    String uid,
    QuickTemplateModel template, {
    required int firstDayOfMonth,
    required String fallbackWalletId,
    String? fallbackCategoryId,
  }) async {
    final now = DateTime.now();
    final tx = TransactionModel(
      id: _uuid.v4(),
      type: template.type,
      amount: template.amount,
      walletId: template.walletId ?? fallbackWalletId,
      categoryId: template.categoryId ?? fallbackCategoryId,
      note: (template.note?.trim().isNotEmpty ?? false)
          ? template.note!.trim()
          : template.title,
      transactionDate: now,
      yearMonth: DateRangeHelper.billingCycleFor(
        now,
        firstDayOfMonth: firstDayOfMonth,
      ),
    );

    final batch = _db.batch();
    _txRepo.addTransactionToBatch(uid, batch, tx);
    batch.update(FirestorePaths.userDoc(uid), {
      'quickTemplates.${template.id}.usageCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return tx;
  }

  /// Hoàn tác giao dịch vừa tạo từ mẫu và trừ lại usageCount.
  Future<void> undoOneTapTransaction(
    String uid,
    TransactionModel tx,
    String templateId,
  ) async {
    await _txRepo.deleteTransaction(uid, tx);
    await FirestorePaths.userDoc(uid).update({
      'quickTemplates.$templateId.usageCount': FieldValue.increment(-1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Tạo danh sách mẫu phổ biến mặc định, tự khớp danh mục & ví hiện có.
  static List<QuickTemplateModel> buildStarterTemplates({
    required List<WalletModel> wallets,
    required List<CategoryModel> categories,
  }) {
    final activeWallets = wallets.where((w) => !w.isArchived).toList();
    final defaultWalletId =
        activeWallets.isNotEmpty ? activeWallets.first.id : null;
    final expenseCats =
        categories.where((c) => !c.isArchived && c.type == 'expense').toList();

    CategoryModel? matchCategory(List<String> keywords) {
      for (final cat in expenseCats) {
        final lower = cat.name.toLowerCase();
        if (keywords.any((k) => lower.contains(k))) return cat;
      }
      return expenseCats.isNotEmpty ? expenseCats.first : null;
    }

    final foodCat = matchCategory(['ăn', 'uống', 'cà phê', 'coffee']);
    final transportCat = matchCategory(['di chuyển', 'xe', 'xăng', 'giao thông']);

    return [
      QuickTemplateModel(
        id: _uuid.v4(),
        title: 'Cà phê sáng',
        type: 'expense',
        amount: 35000,
        categoryId: foodCat?.id,
        walletId: defaultWalletId,
        note: 'Cà phê sáng',
        iconKey: 'coffee',
        colorHex: foodCat?.colorHex ?? '#D97706',
      ),
      QuickTemplateModel(
        id: _uuid.v4(),
        title: 'Ăn trưa',
        type: 'expense',
        amount: 45000,
        categoryId: foodCat?.id,
        walletId: defaultWalletId,
        note: 'Ăn trưa',
        iconKey: 'fork_knife',
        colorHex: foodCat?.colorHex ?? '#EA580C',
      ),
      QuickTemplateModel(
        id: _uuid.v4(),
        title: 'Gửi xe',
        type: 'expense',
        amount: 5000,
        categoryId: transportCat?.id,
        walletId: defaultWalletId,
        note: 'Phí gửi xe',
        iconKey: 'car',
        colorHex: transportCat?.colorHex ?? '#0284C7',
      ),
      QuickTemplateModel(
        id: _uuid.v4(),
        title: 'Đổ xăng',
        type: 'expense',
        amount: 70000,
        categoryId: transportCat?.id,
        walletId: defaultWalletId,
        note: 'Đổ xăng xe máy',
        iconKey: 'car',
        colorHex: transportCat?.colorHex ?? '#0D9488',
      ),
    ];
  }

  /// Lọc danh sách mẫu gợi ý, loại bỏ các mẫu đã tồn tại (so khớp tên không phân biệt hoa thường + loại thu/chi).
  static List<QuickTemplateModel> filterMissingStarterTemplates({
    required List<QuickTemplateModel> existing,
    required List<QuickTemplateModel> starters,
  }) {
    String keyOf(QuickTemplateModel t) =>
        '${t.type}::${t.title.trim().toLowerCase()}';

    final existingKeys = existing.map(keyOf).toSet();
    final seenStarterKeys = <String>{};
    final missing = <QuickTemplateModel>[];

    for (final starter in starters) {
      final key = keyOf(starter);
      if (!existingKeys.contains(key) && seenStarterKeys.add(key)) {
        missing.add(starter);
      }
    }
    return missing;
  }

  Future<void> addStarterTemplates(
    String uid,
    List<QuickTemplateModel> templates,
  ) async {
    if (templates.isEmpty) return;
    await FirestorePaths.userDoc(uid).set({
      'quickTemplates': {
        for (final t in templates) t.id: t.toEmbeddedMap(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
