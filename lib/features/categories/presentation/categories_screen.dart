import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:uuid/uuid.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  String _selectedType = 'expense';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesProvider).value ?? const <CategoryModel>[];
    final active = all
        .where((c) => c.type == _selectedType && !c.isArchived)
        .toList();
    final archived = all
        .where((c) => c.type == _selectedType && c.isArchived)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý danh mục')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, defaultType: _selectedType),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm danh mục'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'expense', label: Text('Chi tiêu')),
                      ButtonSegment(value: 'income', label: Text('Thu nhập')),
                    ],
                    selected: {_selectedType},
                    onSelectionChanged: (v) =>
                        setState(() => _selectedType = v.first),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  children: [
                    Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < active.length; i++) ...[
                            ListTile(
                              leading: CategoryIconBadge(
                                iconKey: active[i].iconKey,
                                colorHex: active[i].colorHex,
                              ),
                              title: Text(active[i].name),
                              subtitle: active[i].isDefault
                                  ? const Text('Mặc định')
                                  : const Text('Tùy chỉnh'),
                              trailing: const Icon(
                                Icons.edit_outlined,
                                size: 18,
                              ),
                              onTap: () => _openEditor(
                                context,
                                existing: active[i],
                                defaultType: _selectedType,
                              ),
                            ),
                            if (i < active.length - 1)
                              const Divider(indent: 70),
                          ],
                        ],
                      ),
                    ),
                    if (archived.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Đã lưu trữ (${archived.length})',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: Column(
                          children: archived
                              .map(
                                (c) => ListTile(
                                  leading: Opacity(
                                    opacity: 0.5,
                                    child: CategoryIconBadge(
                                      iconKey: c.iconKey,
                                      colorHex: c.colorHex,
                                    ),
                                  ),
                                  title: Text(c.name),
                                  trailing: TextButton(
                                    onPressed: () {
                                      final uid = ref.read(currentUidProvider);
                                      if (uid != null) {
                                        ref
                                            .read(categoryRepositoryProvider)
                                            .setArchived(uid, c.id, false);
                                      }
                                    },
                                    child: const Text('Khôi phục'),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context, {
    CategoryModel? existing,
    required String defaultType,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CategoryEditorSheet(
        existing: existing,
        defaultType: defaultType,
      ),
    );
  }
}

class _CategoryEditorSheet extends ConsumerStatefulWidget {
  const _CategoryEditorSheet({
    this.existing,
    required this.defaultType,
  });

  final CategoryModel? existing;
  final String defaultType;

  @override
  ConsumerState<_CategoryEditorSheet> createState() =>
      _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends ConsumerState<_CategoryEditorSheet> {
  static const _uuid = Uuid();
  late TextEditingController _nameCtrl;
  late String _type;
  late String _iconKey;
  late String _colorHex;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _type = c?.type ?? widget.defaultType;
    _iconKey = c?.iconKey ?? 'fork_knife';
    _colorHex = c?.colorHex ?? '#EA580C';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final uid = ref.read(currentUidProvider);
    final name = _nameCtrl.text.trim();
    if (uid == null || name.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(categoryRepositoryProvider);
      if (_isEditing) {
        await repo.saveCategory(
          uid,
          widget.existing!.copyWith(
            name: name,
            type: _type,
            iconKey: _iconKey,
            colorHex: _colorHex,
          ),
        );
      } else {
        final count = ref.read(categoriesProvider).value?.length ?? 0;
        await repo.saveCategory(
          uid,
          CategoryModel(
            id: _uuid.v4(),
            name: name,
            type: _type,
            iconKey: _iconKey,
            colorHex: _colorHex,
            sortOrder: count,
          ),
          isNew: true,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu danh mục: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  _isEditing ? 'Sửa danh mục' : 'Thêm danh mục mới',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                if (_isEditing)
                  TextButton.icon(
                    onPressed: () async {
                      final uid = ref.read(currentUidProvider);
                      if (uid != null) {
                        await ref
                            .read(categoryRepositoryProvider)
                            .setArchived(uid, widget.existing!.id, true);
                        if (context.mounted) Navigator.pop(context);
                      }
                    },
                    icon: Icon(
                      Icons.archive_outlined,
                      size: 18,
                      color: colors.expense,
                    ),
                    label: Text(
                      'Lưu trữ',
                      style: TextStyle(color: colors.expense),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên danh mục',
                hintText: 'VD: Thú cưng, Thể thao, Cắt tóc',
              ),
            ),
            const SizedBox(height: 14),
            Text('Biểu tượng', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: IconRegistry.availableKeys
                  .map(
                    (k) => InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _iconKey = k),
                      child: CategoryIconBadge(
                        iconKey: k,
                        colorHex: _colorHex,
                        size: 40,
                        iconSize: 20,
                        isSelected: _iconKey == k,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Text('Màu sắc', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: IconRegistry.colorPaletteHex
                  .map(
                    (hex) => InkWell(
                      onTap: () => setState(() => _colorHex = hex),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: IconRegistry.parseColor(hex),
                          shape: BoxShape.circle,
                          border: _colorHex == hex
                              ? Border.all(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(_isEditing ? 'Lưu thay đổi' : 'Tạo danh mục'),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
