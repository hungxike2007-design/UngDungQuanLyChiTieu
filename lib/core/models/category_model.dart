import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    this.parentId,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorHex,
    this.sortOrder = 0,
    this.isDefault = false,
    this.isArchived = false,
  });

  final String id;
  final String? parentId;
  final String name;

  /// `expense` | `income`
  final String type;
  final String iconKey;
  final String colorHex;
  final int sortOrder;
  final bool isDefault;
  final bool isArchived;

  factory CategoryModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return CategoryModel(
      id: doc.id,
      parentId: data['parentId'] as String?,
      name: (data['name'] as String?) ?? 'Danh mục',
      type: (data['type'] as String?) ?? 'expense',
      iconKey: (data['iconKey'] as String?) ?? 'dots_three_circle',
      colorHex: (data['colorHex'] as String?) ?? '#64748B',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      isDefault: (data['isDefault'] as bool?) ?? false,
      isArchived: (data['isArchived'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) => {
        'parentId': parentId,
        'name': name,
        'type': type,
        'iconKey': iconKey,
        'colorHex': colorHex,
        'sortOrder': sortOrder,
        'isDefault': isDefault,
        'isArchived': isArchived,
        if (isNew) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  CategoryModel copyWith({
    String? parentId,
    String? name,
    String? type,
    String? iconKey,
    String? colorHex,
    int? sortOrder,
    bool? isArchived,
  }) {
    return CategoryModel(
      id: id,
      parentId: parentId ?? this.parentId,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
