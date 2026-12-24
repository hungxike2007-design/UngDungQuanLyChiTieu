import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quanlychitieu_app/core/firebase/firestore_paths.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';

class CategoryRepository {
  Stream<List<CategoryModel>> watchCategories(String uid) {
    return FirestorePaths.categories(uid)
        .orderBy('sortOrder')
        .snapshots()
        .map((snap) => snap.docs.map(CategoryModel.fromDoc).toList());
  }

  Future<void> saveCategory(
    String uid,
    CategoryModel category, {
    bool isNew = false,
  }) async {
    await FirestorePaths.categoryDoc(uid, category.id).set(
      category.toMap(isNew: isNew),
      SetOptions(merge: true),
    );
  }

  Future<void> setArchived(String uid, String categoryId, bool archived) async {
    await FirestorePaths.categoryDoc(uid, categoryId).update({
      'isArchived': archived,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
