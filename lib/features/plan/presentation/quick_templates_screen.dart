import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';
import 'package:quanlychitieu_app/core/models/quick_template_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/widgets/amount_text.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/state_views.dart';
import 'package:quanlychitieu_app/features/plan/data/quick_template_repository.dart';
import 'package:uuid/uuid.dart';

/// Ghi nhận ngay 1 giao dịch từ [template] và hiện SnackBar Hoàn tác trong 5 giây.
Future<void> triggerOneTapTemplate(
  BuildContext context,
  WidgetRef ref,
  QuickTemplateModel template,
) async {
  final uid = ref.read(currentUidProvider);
  if (uid == null) return;

  final activeWallets = ref.read(activeWalletsProvider);
  if (activeWallets.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Vui lòng tạo ít nhất 1 ví trước.')),
    );
    return;
  }

  final profile = ref.read(userProfileProvider).value;
  final defaultWalletId =
      profile?.defaultWalletId ?? activeWallets.first.id;
  final resolvedWalletId =
      activeWallets.any((w) => w.id == template.walletId)
          ? template.walletId!
          : defaultWalletId;

  final categories = ref
      .read(activeCategoriesProvider)
      .where((c) => c.type == template.type)
      .toList();
  final resolvedCategoryId =
      categories.any((c) => c.id == template.categoryId)
          ? template.categoryId
          : (categories.isNotEmpty ? categories.first.id : null);

  final repo = ref.read(quickTemplateRepositoryProvider);
  final createdTx = await repo.recordOneTapTransaction(
    uid,
    template,
    firstDayOfMonth: profile?.firstDayOfMonth ?? 1,
    fallbackWalletId: resolvedWalletId,
    fallbackCategoryId: resolvedCategoryId,
  );

  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 5),
      content: Text(
        'Đã ghi "${template.title}" (${CurrencyFormatter.formatVnd(template.amount)})',
      ),
      action: SnackBarAction(
        label: 'Hoàn tác',
        onPressed: () {
          repo.undoOneTapTransaction(uid, createdTx, template.id);
        },
      ),
    ),
  );
}

class QuickTemplatesScreen extends ConsumerStatefulWidget {
  const QuickTemplatesScreen({super.key});

  @override
  ConsumerState<QuickTemplatesScreen> createState() =>
      _QuickTemplatesScreenState();
}

class _QuickTemplatesScreenState extends ConsumerState<QuickTemplatesScreen> {
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = <String>{};
  bool _isDeletingMany = false;

  void _enterSelectionMode([String? initialId]) {
    setState(() {
      _isSelectionMode = true;
      if (initialId != null) _selectedIds.add(initialId);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _toggleSelectAll(List<QuickTemplateModel> templates) {
    final allIds = templates.map((t) => t.id).toSet();
    setState(() {
      if (_selectedIds.length == allIds.length && allIds.isNotEmpty) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(allIds);
      }
    });
  }

  Future<void> _confirmDeleteSelected(List<QuickTemplateModel> templates) async {
    final validIds = templates
        .where((t) => _selectedIds.contains(t.id))
        .map((t) => t.id)
        .toList();
    if (validIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa nhiều mẫu chi tiêu'),
        content: Text(
          'Bạn có chắc chắn muốn xóa ${validIds.length} mẫu đã chọn không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.appColors.expense,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Xóa (${validIds.length})'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final uid = ref.read(currentUidProvider);
    if (uid == null) return;

    setState(() => _isDeletingMany = true);
    try {
      await ref
          .read(quickTemplateRepositoryProvider)
          .deleteTemplates(uid, validIds);
      if (!mounted) return;
      _exitSelectionMode();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã xóa ${validIds.length} mẫu chi tiêu nhanh.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể xóa mẫu: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeletingMany = false);
    }
  }

  Future<void> _addStarterSuggestions(
    List<QuickTemplateModel> existingTemplates,
  ) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final wallets = ref.read(activeWalletsProvider);
    final categories = ref.read(activeCategoriesProvider);
    final starters = QuickTemplateRepository.buildStarterTemplates(
      wallets: wallets,
      categories: categories,
    );
    final missing = QuickTemplateRepository.filterMissingStarterTemplates(
      existing: existingTemplates,
      starters: starters,
    );

    if (missing.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tất cả mẫu gợi ý nhanh đã có sẵn, không thêm trùng.'),
          ),
        );
      return;
    }

    await ref
        .read(quickTemplateRepositoryProvider)
        .addStarterTemplates(uid, missing);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã thêm ${missing.length} mẫu gợi ý nhanh mới.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final templatesAsync = ref.watch(quickTemplatesProvider);
    final templatesList = templatesAsync.value ?? const <QuickTemplateModel>[];
    final catMap = ref.watch(categoriesMapProvider);
    final walletMap = ref.watch(walletsMapProvider);
    final hideBalance = ref.watch(isBalanceHiddenProvider);
    final colors = context.appColors;
    final theme = Theme.of(context);

    final validSelectedCount =
        templatesList.where((t) => _selectedIds.contains(t.id)).length;
    final allSelected =
        templatesList.isNotEmpty && validSelectedCount == templatesList.length;

    return Scaffold(
      appBar: _isSelectionMode
          ? AppBar(
              leading: IconButton(
                tooltip: 'Hủy chọn',
                onPressed: _isDeletingMany ? null : _exitSelectionMode,
                icon: const Icon(Icons.close_rounded),
              ),
              title: Text('Đã chọn $validSelectedCount mẫu'),
              actions: [
                IconButton(
                  tooltip: allSelected ? 'Bỏ chọn tất cả' : 'Chọn tất cả',
                  onPressed: _isDeletingMany
                      ? null
                      : () => _toggleSelectAll(templatesList),
                  icon: Icon(
                    allSelected
                        ? Icons.deselect_rounded
                        : Icons.select_all_rounded,
                  ),
                ),
                IconButton(
                  tooltip: 'Xóa các mẫu đã chọn',
                  onPressed: (_isDeletingMany || validSelectedCount == 0)
                      ? null
                      : () => _confirmDeleteSelected(templatesList),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: validSelectedCount > 0 ? colors.expense : null,
                  ),
                ),
              ],
            )
          : AppBar(
              title: const Text('Mẫu chi tiêu nhanh'),
              actions: [
                if (templatesList.isNotEmpty)
                  IconButton(
                    tooltip: 'Chọn nhiều để xóa',
                    onPressed: () => _enterSelectionMode(),
                    icon: const Icon(Icons.checklist_rounded),
                  ),
                IconButton(
                  tooltip: 'Thêm mẫu gợi ý (không trùng)',
                  onPressed: () => _addStarterSuggestions(templatesList),
                  icon: const Icon(Icons.auto_awesome_outlined),
                ),
              ],
            ),
      floatingActionButton: _isSelectionMode
          ? (validSelectedCount > 0
              ? FloatingActionButton.extended(
                  backgroundColor: colors.expense,
                  foregroundColor: Colors.white,
                  onPressed: _isDeletingMany
                      ? null
                      : () => _confirmDeleteSelected(templatesList),
                  icon: _isDeletingMany
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.delete_outline_rounded),
                  label: Text('Xóa ($validSelectedCount)'),
                )
              : null)
          : FloatingActionButton.extended(
              onPressed: () => showQuickTemplateEditorSheet(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tạo mẫu mới'),
            ),
      body: SafeArea(
        top: false,
        child: templatesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorStateView(message: 'Không tải được mẫu: $e'),
          data: (templates) {
            if (templates.isEmpty) {
              return EmptyStateView(
                icon: Icons.bolt_rounded,
                title: 'Chưa có mẫu chi tiêu nhanh',
                subtitle:
                    'Tạo mẫu cho các khoản lặp lại hằng ngày như Cà phê, Ăn trưa, Đổ xăng để ghi nhận chỉ với 1 chạm.',
                actionLabel: 'Thêm 4 mẫu gợi ý phổ biến',
                onAction: () => _addStarterSuggestions(templates),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
              itemCount: templates.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final t = templates[index];
                final cat = t.categoryId != null ? catMap[t.categoryId] : null;
                final wallet =
                    t.walletId != null ? walletMap[t.walletId] : null;
                final iconKey = cat?.iconKey ?? t.iconKey;
                final colorHex = cat?.colorHex ?? t.colorHex;
                final isSelected = _selectedIds.contains(t.id);

                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : colors.subtleBorder,
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleSelection(t.id);
                      } else {
                        triggerOneTapTemplate(context, ref, t);
                      }
                    },
                    onLongPress: () {
                      if (!_isSelectionMode) {
                        _enterSelectionMode(t.id);
                      } else {
                        _toggleSelection(t.id);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          if (_isSelectionMode) ...[
                            Checkbox(
                              value: isSelected,
                              onChanged: (_) => _toggleSelection(t.id),
                            ),
                            const SizedBox(width: 4),
                          ],
                          CategoryIconBadge(
                            iconKey: iconKey,
                            colorHex: colorHex,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.title,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (cat != null) cat.name,
                                    if (wallet != null) wallet.name,
                                    if (t.usageCount > 0)
                                      'Đã dùng ${t.usageCount} lần',
                                  ].join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              AmountText(
                                amount: t.isIncome ? t.amount : -t.amount,
                                hidden: hideBalance,
                                showPlusSign: true,
                                color:
                                    t.isIncome ? colors.income : colors.expense,
                                style: theme.textTheme.titleMedium,
                              ),
                              if (!_isSelectionMode) ...[
                                const SizedBox(height: 4),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 28,
                                    minHeight: 28,
                                  ),
                                  tooltip: 'Sửa mẫu',
                                  onPressed: () => showQuickTemplateEditorSheet(
                                    context,
                                    existing: t,
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Mở sheet Tạo / Sửa mẫu chi tiêu nhanh.
Future<void> showQuickTemplateEditorSheet(
  BuildContext context, {
  QuickTemplateModel? existing,
  String? prefillTitle,
  String? prefillType,
  int? prefillAmount,
  String? prefillCategoryId,
  String? prefillWalletId,
  String? prefillNote,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _QuickTemplateEditorSheet(
      existing: existing,
      prefillTitle: prefillTitle,
      prefillType: prefillType,
      prefillAmount: prefillAmount,
      prefillCategoryId: prefillCategoryId,
      prefillWalletId: prefillWalletId,
      prefillNote: prefillNote,
    ),
  );
}

class _QuickTemplateEditorSheet extends ConsumerStatefulWidget {
  const _QuickTemplateEditorSheet({
    this.existing,
    this.prefillTitle,
    this.prefillType,
    this.prefillAmount,
    this.prefillCategoryId,
    this.prefillWalletId,
    this.prefillNote,
  });

  final QuickTemplateModel? existing;
  final String? prefillTitle;
  final String? prefillType;
  final int? prefillAmount;
  final String? prefillCategoryId;
  final String? prefillWalletId;
  final String? prefillNote;

  @override
  ConsumerState<_QuickTemplateEditorSheet> createState() =>
      _QuickTemplateEditorSheetState();
}

class _QuickTemplateEditorSheetState
    extends ConsumerState<_QuickTemplateEditorSheet> {
  static const _uuid = Uuid();

  late String _type;
  late TextEditingController _titleCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _noteCtrl;
  String? _selectedCategoryId;
  String? _selectedWalletId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? (widget.prefillType == 'income' ? 'income' : 'expense');
    _titleCtrl = TextEditingController(
      text: e?.title ?? widget.prefillTitle ?? '',
    );
    final initAmount = e?.amount ?? widget.prefillAmount;
    _amountCtrl = TextEditingController(
      text: initAmount != null && initAmount > 0 ? initAmount.toString() : '',
    );
    _noteCtrl = TextEditingController(
      text: e?.note ?? widget.prefillNote ?? '',
    );
    _selectedCategoryId = e?.categoryId ?? widget.prefillCategoryId;
    _selectedWalletId = e?.walletId ?? widget.prefillWalletId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(activeWalletsProvider);
    final categories = ref
        .watch(activeCategoriesProvider)
        .where((c) => c.type == _type)
        .toList();

    final effectiveWalletId = wallets.any((w) => w.id == _selectedWalletId)
        ? _selectedWalletId
        : (wallets.isNotEmpty ? wallets.first.id : null);
    final effectiveCatId = categories.any((c) => c.id == _selectedCategoryId)
        ? _selectedCategoryId
        : (categories.isNotEmpty ? categories.first.id : null);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    widget.existing != null
                        ? 'Chỉnh sửa mẫu nhanh'
                        : 'Tạo mẫu chi tiêu nhanh',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  if (widget.existing != null)
                    IconButton(
                      tooltip: 'Xóa mẫu',
                      onPressed: _isSaving ? null : _delete,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Chi tiêu')),
                  ButtonSegment(value: 'income', label: Text('Thu nhập')),
                ],
                selected: {_type},
                onSelectionChanged: (v) {
                  setState(() {
                    _type = v.first;
                    _selectedCategoryId = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên mẫu',
                  hintText: 'VD: Cà phê sáng, Ăn trưa, Đổ xăng...',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền (VND)',
                  hintText: 'VD: 35000',
                ),
              ),
              const SizedBox(height: 12),
              if (categories.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: effectiveCatId,
                  decoration: const InputDecoration(labelText: 'Danh mục'),
                  items: categories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Row(
                            children: [
                              Icon(
                                IconRegistry.getIcon(c.iconKey),
                                size: 18,
                                color: IconRegistry.parseColor(c.colorHex),
                              ),
                              const SizedBox(width: 8),
                              Text(c.name),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedCategoryId = v),
                ),
              const SizedBox(height: 12),
              if (wallets.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: effectiveWalletId,
                  decoration: const InputDecoration(labelText: 'Ví mặc định'),
                  items: wallets
                      .map(
                        (w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(w.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedWalletId = v),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (tùy chọn)',
                  hintText: 'Để trống sẽ lấy theo tên mẫu',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _isSaving
                    ? null
                    : () => _save(effectiveWalletId, effectiveCatId, categories),
                child: Text(
                  _isSaving
                      ? 'Đang lưu...'
                      : (widget.existing != null ? 'Cập nhật mẫu' : 'Lưu mẫu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(
    String? walletId,
    String? categoryId,
    List<dynamic> categories,
  ) async {
    final title = _titleCtrl.text.trim();
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (title.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập tên mẫu và số tiền hợp lệ.'),
        ),
      );
      return;
    }

    final uid = ref.read(currentUidProvider);
    if (uid == null) return;

    setState(() => _isSaving = true);
    try {
      final matchedCat = categories
          .where((c) => c.id == categoryId)
          .firstOrNull;
      final existing = widget.existing;
      final model = QuickTemplateModel(
        id: existing?.id ?? _uuid.v4(),
        title: title,
        type: _type,
        amount: amount,
        categoryId: categoryId,
        walletId: walletId,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        iconKey: matchedCat?.iconKey ?? existing?.iconKey ?? 'coffee',
        colorHex: matchedCat?.colorHex ?? existing?.colorHex ?? '#D97706',
        usageCount: existing?.usageCount ?? 0,
      );
      await ref
          .read(quickTemplateRepositoryProvider)
          .saveTemplate(uid, model, isNew: existing == null);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final uid = ref.read(currentUidProvider);
    final existing = widget.existing;
    if (uid == null || existing == null) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(quickTemplateRepositoryProvider)
          .deleteTemplate(uid, existing.id);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
