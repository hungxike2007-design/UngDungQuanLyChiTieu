import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/app/theme/icon_registry.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/transaction_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/services/notification_service.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/utils/math_evaluator.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/core/widgets/custom_numpad.dart';
import 'package:quanlychitieu_app/features/plan/presentation/quick_templates_screen.dart';
import 'package:quanlychitieu_app/features/transactions/data/receipt_ocr_service.dart';
import 'package:quanlychitieu_app/features/transactions/domain/smart_transaction_parser.dart';
import 'package:quanlychitieu_app/features/transactions/presentation/smart_quick_input_sheet.dart';
import 'package:uuid/uuid.dart';

/// Mở modal Thêm / Sửa giao dịch nhanh (< 5 giây).
Future<void> showQuickAddSheet(
  BuildContext context, {
  TransactionModel? initialTransaction,
  SmartTransactionDraft? initialDraft,
  String initialType = 'expense',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => QuickAddSheet(
      initialTransaction: initialTransaction,
      initialDraft: initialDraft,
      initialType: initialType,
    ),
  );
}

class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({
    super.key,
    this.initialTransaction,
    this.initialDraft,
    this.initialType = 'expense',
  });

  final TransactionModel? initialTransaction;
  final SmartTransactionDraft? initialDraft;
  final String initialType;

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  static const _uuid = Uuid();

  late String _type;
  late String _expression;
  String? _selectedWalletId;
  String? _selectedToWalletId;
  String? _selectedCategoryId;
  late DateTime _selectedDate;
  late TextEditingController _noteCtrl;
  late List<String> _tags;
  bool _isSaving = false;
  bool _isScanning = false;
  final _ocrService = ReceiptOcrService();

  bool get _isEditing => widget.initialTransaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.initialTransaction;
    final draft = tx == null ? widget.initialDraft : null;
    _type = tx?.type ?? draft?.type ?? widget.initialType;
    _expression = tx != null
        ? tx.amount.toString()
        : (draft?.hasAmount == true ? draft!.amount.toString() : '');
    _selectedWalletId = tx?.walletId ?? draft?.walletId;
    _selectedToWalletId = tx?.toWalletId ?? draft?.toWalletId;
    _selectedCategoryId = tx?.categoryId ?? draft?.categoryId;
    _selectedDate = tx?.transactionDate ?? draft?.transactionDate ?? DateTime.now();
    _noteCtrl = TextEditingController(text: tx?.note ?? draft?.note ?? '');
    _tags = List<String>.from(tx?.tags ?? draft?.tags ?? const []);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  int? get _evaluatedAmount => MathEvaluator.evaluate(_expression);

  void _onKeyTap(String key) {
    setState(() {
      const operators = {'+', '-', '×', '÷'};
      if (operators.contains(key)) {
        if (_expression.isEmpty) return;
        final last = _expression[_expression.length - 1];
        if (operators.contains(last)) {
          _expression = _expression.substring(0, _expression.length - 1) + key;
        } else {
          _expression += key;
        }
        return;
      }

      if (_expression.length >= 24) return;
      if (_expression == '0' && (key == '0' || key == '000')) return;
      if (_expression.isEmpty && key == '000') return;
      _expression += key;
    });
  }

  void _onBackspace() {
    if (_expression.isEmpty) return;
    setState(() {
      _expression = _expression.substring(0, _expression.length - 1);
    });
  }

  void _onClear() => setState(() => _expression = '');

  void _onEvaluate() {
    final val = _evaluatedAmount;
    if (val != null) {
      setState(() => _expression = val.toString());
    }
  }

  Future<void> _openSmartQuickInput() async {
    final draft = await showSmartQuickInputSheet(
      context,
      autoStartListening: true,
    );
    if (draft == null || !mounted) return;

    final wallets = ref.read(activeWalletsProvider);
    final categories = ref.read(activeCategoriesProvider);

    setState(() {
      _type = draft.type;
      if (draft.hasAmount) {
        _expression = draft.amount.toString();
      }
      if (draft.walletId != null &&
          wallets.any((w) => w.id == draft.walletId)) {
        _selectedWalletId = draft.walletId;
      }
      if (draft.type == 'transfer') {
        _selectedCategoryId = null;
        if (draft.toWalletId != null &&
            draft.toWalletId != _selectedWalletId &&
            wallets.any((w) => w.id == draft.toWalletId)) {
          _selectedToWalletId = draft.toWalletId;
        }
      } else {
        _selectedToWalletId = null;
        if (draft.categoryId != null &&
            categories.any(
              (c) => c.id == draft.categoryId && c.type == draft.type,
            )) {
          _selectedCategoryId = draft.categoryId;
        }
      }
      if (draft.transactionDate != null) {
        _selectedDate = draft.transactionDate!;
      }
      if (draft.note.isNotEmpty) {
        _noteCtrl.text = draft.note;
      }
      if (draft.tags.isNotEmpty) {
        _tags = List<String>.from(draft.tags);
      }
    });

    final msg = draft.hasAmount
        ? 'Đã điền nhanh: ${CurrencyFormatter.formatVnd(draft.amount!)}${draft.note.isNotEmpty ? ' • ${draft.note}' : ''}'
        : 'Đã điền các thông tin nhận diện được. Bạn hãy nhập thêm số tiền nhé.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _scanReceipt() async {
    if (!_ocrService.isSupportedPlatform) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Quét hóa đơn OCR chỉ hoạt động trên điện thoại Android và iOS.',
          ),
        ),
      );
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Chụp ảnh hóa đơn'),
              subtitle: const Text('Tự nhận diện tổng tiền & ngày trên máy'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn ảnh từ thư viện'),
              subtitle: const Text('Hỗ trợ ảnh bill quán ăn, siêu thị, chuyển khoản'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    setState(() => _isScanning = true);
    try {
      final result = await _ocrService.pickAndScan(source);
      if (result == null || !mounted) return;

      final activeCats = ref.read(activeCategoriesProvider);
      setState(() {
        _type = 'expense';
        if (result.amount != null && result.amount! > 0) {
          _expression = result.amount.toString();
        }
        if (result.date != null) {
          _selectedDate = DateTime(
            result.date!.year,
            result.date!.month,
            result.date!.day,
            _selectedDate.hour,
            _selectedDate.minute,
          );
        }
        if (result.merchantName != null && _noteCtrl.text.trim().isEmpty) {
          _noteCtrl.text = result.merchantName!;
        }
        if (result.suggestedCategoryId != null &&
            activeCats.any((c) => c.id == result.suggestedCategoryId)) {
          _selectedCategoryId = result.suggestedCategoryId;
        }
      });

      final msg = result.amount != null
          ? 'Đã quét hóa đơn: ${CurrencyFormatter.formatVnd(result.amount!)}${result.merchantName != null ? ' • ${result.merchantName}' : ''}'
          : 'Đã quét xong nhưng không tìm thấy tổng tiền rõ ràng. Bạn hãy nhập thủ công nhé.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể quét hóa đơn: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDate.hour,
        _selectedDate.minute,
      );
    });
  }

  Future<void> _openNoteAndTagsDialog() async {
    final tagsCtrl = TextEditingController(text: _tags.join(', '));
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ghi chú & Thẻ nhãn'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _noteCtrl,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Ghi chú',
                hintText: 'VD: Ăn trưa cùng đồng nghiệp',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: tagsCtrl,
              decoration: const InputDecoration(
                labelText: 'Thẻ nhãn (cách nhau bởi dấu phẩy)',
                hintText: 'VD: cong-tac, du-lich',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Đóng'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _tags = tagsCtrl.text
            .split(',')
            .map((e) => e.trim().replaceAll('#', ''))
            .where((e) => e.isNotEmpty)
            .take(5)
            .toList();
      });
    }
    tagsCtrl.dispose();
  }

  Future<void> _showAllCategoriesPicker(List<CategoryModel> categories) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chọn danh mục',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: categories.length,
                  itemBuilder: (_, i) {
                    final c = categories[i];
                    final selected = c.id == _selectedCategoryId;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.pop(ctx, c.id),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CategoryIconBadge(
                            iconKey: c.iconKey,
                            colorHex: c.colorHex,
                            isSelected: selected,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(ctx).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedCategoryId = picked);
    }
  }

  Future<void> _pickWallet(
    List<WalletModel> wallets, {
    required bool isDestination,
  }) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  isDestination ? 'Chọn ví đích' : 'Chọn ví nguồn',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ),
            ),
            ...wallets.map(
              (w) => ListTile(
                leading: CategoryIconBadge(
                  iconKey: w.iconKey,
                  colorHex: w.colorHex,
                  size: 40,
                  iconSize: 20,
                ),
                title: Text(w.name),
                subtitle: Text(w.typeLabel),
                trailing: Text(
                  CurrencyFormatter.formatVnd(w.currentBalance),
                  style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontFeatures: AppTypography.tabularFeatures,
                      ),
                ),
                onTap: () => Navigator.pop(ctx, w.id),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isDestination) {
          _selectedToWalletId = picked;
        } else {
          _selectedWalletId = picked;
          if (_selectedToWalletId == picked) {
            _selectedToWalletId = null;
          }
        }
      });
    }
  }

  String? _resolveWalletId(
    List<WalletModel> wallets,
    String? defaultWalletId,
  ) {
    if (_selectedWalletId != null &&
        wallets.any((w) => w.id == _selectedWalletId)) {
      return _selectedWalletId;
    }
    if (defaultWalletId != null &&
        wallets.any((w) => w.id == defaultWalletId)) {
      return defaultWalletId;
    }
    return wallets.firstOrNull?.id;
  }

  Future<void> _save(
    List<WalletModel> wallets,
    List<CategoryModel> filteredCategories,
  ) async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;

    final amount = _evaluatedAmount;
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền hợp lệ lớn hơn 0.')),
      );
      return;
    }

    final defaultWalletId =
        ref.read(userProfileProvider).value?.defaultWalletId;
    final walletId = _resolveWalletId(wallets, defaultWalletId);
    if (walletId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có ví khả dụng. Vui lòng tạo ví trước.')),
      );
      return;
    }

    String? toWalletId;
    String? categoryId;

    if (_type == 'transfer') {
      toWalletId = _selectedToWalletId ??
          wallets.where((w) => w.id != walletId).firstOrNull?.id;
      if (toWalletId == null || toWalletId == walletId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ví đích phải khác ví nguồn.')),
        );
        return;
      }
    } else {
      categoryId = _selectedCategoryId ?? filteredCategories.firstOrNull?.id;
      if (categoryId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vui lòng chọn danh mục.')),
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final firstDay =
          ref.read(userProfileProvider).value?.firstDayOfMonth ?? 1;
      final yearMonth = DateRangeHelper.billingCycleFor(
        _selectedDate,
        firstDayOfMonth: firstDay,
      );

      final txRepo = ref.read(transactionRepositoryProvider);
      if (_isEditing) {
        final oldTx = widget.initialTransaction!;
        final updated = oldTx.copyWith(
          type: _type,
          amount: amount,
          walletId: walletId,
          toWalletId: toWalletId,
          clearToWalletId: _type != 'transfer',
          categoryId: categoryId,
          clearCategoryId: _type == 'transfer',
          note: _noteCtrl.text.trim(),
          tags: _tags,
          transactionDate: _selectedDate,
          yearMonth: yearMonth,
        );
        await txRepo.updateTransaction(uid, oldTx, updated);
      } else {
        final newTx = TransactionModel(
          id: _uuid.v4(),
          type: _type,
          amount: amount,
          walletId: walletId,
          toWalletId: toWalletId,
          categoryId: categoryId,
          note: _noteCtrl.text.trim(),
          tags: _tags,
          transactionDate: _selectedDate,
          yearMonth: yearMonth,
        );
        await txRepo.addTransaction(uid, newTx);
      }

      // Lưu ví dùng gần nhất làm mặc định
      ref
          .read(authRepositoryProvider)
          .updateSettings(uid, defaultWalletId: walletId);

      // Kiểm tra cảnh báo ngân sách nếu vừa ghi khoản chi tiêu
      if (_type == 'expense') {
        final summary = ref.read(currentMonthlySummaryProvider).value;
        final budgets = ref.read(budgetsProvider).value ?? const [];
        final catsMap = ref.read(categoriesMapProvider);
        for (final b in budgets) {
          if (b.yearMonth != yearMonth && b.yearMonth != 'recurring') continue;
          if (!b.isOverall && b.categoryId != categoryId) continue;
          final baseSpent = b.isOverall
              ? (summary?.totalExpense ?? 0)
              : (summary?.expenseByCategory[b.categoryId] ?? 0);
          final nextSpent = baseSpent + (_isEditing ? 0 : amount);
          if (b.amountLimit > 0) {
            final pct = ((nextSpent / b.amountLimit) * 100).round();
            if (pct >= b.alertThreshold) {
              NotificationService.showBudgetAlert(
                budgetId: b.id,
                label: b.isOverall
                    ? 'Tổng chi tiêu tháng'
                    : (catsMap[b.categoryId]?.name ?? 'Danh mục'),
                percent: pct,
                isExceeded: pct >= 100,
              );
            }
          }
        }
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu giao dịch: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteCurrent() async {
    final uid = ref.read(currentUidProvider);
    final tx = widget.initialTransaction;
    if (uid == null || tx == null) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(transactionRepositoryProvider).deleteTransaction(uid, tx);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể xóa giao dịch: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final wallets = ref.watch(activeWalletsProvider);
    final allCategories = ref.watch(activeCategoriesProvider);
    final defaultWalletId =
        ref.watch(userProfileProvider).value?.defaultWalletId;

    final activeWalletId = _resolveWalletId(wallets, defaultWalletId);
    final activeWallet =
        wallets.where((w) => w.id == activeWalletId).firstOrNull;

    final activeToWalletId = _selectedToWalletId ??
        wallets.where((w) => w.id != activeWalletId).firstOrNull?.id;
    final activeToWallet =
        wallets.where((w) => w.id == activeToWalletId).firstOrNull;

    final filteredCategories = allCategories
        .where((c) => c.type == (_type == 'income' ? 'income' : 'expense'))
        .toList();

    final activeCategoryId =
        filteredCategories.any((c) => c.id == _selectedCategoryId)
            ? _selectedCategoryId
            : filteredCategories.firstOrNull?.id;

    final accentColor = switch (_type) {
      'income' => colors.income,
      'transfer' => colors.transfer,
      _ => colors.expense,
    };

    final amount = _evaluatedAmount ?? 0;
    final willGoNegative = _type == 'expense' &&
        activeWallet != null &&
        activeWallet.type != 'credit' &&
        amount > 0 &&
        activeWallet.currentBalance - amount < 0;

    final quickCategories = filteredCategories.take(7).toList();
    final quickTemplates = ref.watch(quickTemplatesProvider).value ?? const [];

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.90,
      child: Column(
        children: [
          // Top bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Sửa giao dịch' : 'Ghi giao dịch mới',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (!_isEditing) ...[
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed:
                        _isSaving || _isScanning ? null : _openSmartQuickInput,
                    icon: const Icon(Icons.mic_rounded, size: 18),
                    label: const Text('Nói'),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: _isSaving || _isScanning ? null : _scanReceipt,
                    icon: _isScanning
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.document_scanner_outlined, size: 18),
                    label: const Text('Bill'),
                  ),
                ],
                if (_type != 'transfer')
                  IconButton(
                    tooltip: 'Lưu làm mẫu nhanh',
                    onPressed: _isSaving
                        ? null
                        : () => showQuickTemplateEditorSheet(
                              context,
                              prefillTitle: _noteCtrl.text.trim(),
                              prefillType: _type,
                              prefillAmount: _evaluatedAmount,
                              prefillCategoryId: activeCategoryId,
                              prefillWalletId: activeWalletId,
                              prefillNote: _noteCtrl.text.trim(),
                            ),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 20),
                  ),
                if (_isEditing)
                  IconButton(
                    tooltip: 'Xóa giao dịch',
                    onPressed: _isSaving ? null : _deleteCurrent,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.expense,
                    ),
                  ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),

          if (!_isEditing && quickTemplates.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: quickTemplates.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, index) {
                    final t = quickTemplates[index];
                    return ActionChip(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        IconRegistry.getIcon(t.iconKey),
                        size: 16,
                        color: IconRegistry.parseColor(t.colorHex),
                      ),
                      label: Text(
                        '${t.title} • ${CurrencyFormatter.formatVnd(t.amount)}',
                        style: theme.textTheme.labelSmall,
                      ),
                      onPressed: () {
                        setState(() {
                          _type = t.type;
                          _expression = t.amount.toString();
                          if (t.categoryId != null) {
                            _selectedCategoryId = t.categoryId;
                          }
                          if (t.walletId != null) {
                            _selectedWalletId = t.walletId;
                          }
                          _noteCtrl.text =
                              (t.note?.trim().isNotEmpty ?? false)
                                  ? t.note!.trim()
                                  : t.title;
                        });
                      },
                    );
                  },
                ),
              ),
            ),

          // Type selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'expense',
                  label: Text('Chi tiêu'),
                  icon: Icon(Icons.north_east_rounded, size: 16),
                ),
                ButtonSegment(
                  value: 'income',
                  label: Text('Thu nhập'),
                  icon: Icon(Icons.south_west_rounded, size: 16),
                ),
                ButtonSegment(
                  value: 'transfer',
                  label: Text('Chuyển ví'),
                  icon: Icon(Icons.swap_horiz_rounded, size: 16),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) {
                setState(() {
                  _type = s.first;
                  _selectedCategoryId = null;
                });
              },
            ),
          ),

          // Amount display
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: accentColor.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (MathEvaluator.hasOperator(_expression))
                    Text(
                      _expression,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontFeatures: AppTypography.tabularFeatures,
                      ),
                    ),
                  Text(
                    CurrencyFormatter.formatVnd(amount),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: accentColor,
                      fontFeatures: AppTypography.tabularFeatures,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (willGoNegative)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: colors.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Số dư ví "${activeWallet.name}" sẽ bị âm (bạn vẫn có thể lưu).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Scrollable middle (Categories / Wallets / Chips)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_type == 'transfer') ...[
                    Row(
                      children: [
                        Expanded(
                          child: _WalletSelectorCard(
                            label: 'Từ ví',
                            wallet: activeWallet,
                            onTap: () =>
                                _pickWallet(wallets, isDestination: false),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.arrow_forward_rounded),
                        ),
                        Expanded(
                          child: _WalletSelectorCard(
                            label: 'Đến ví',
                            wallet: activeToWallet,
                            onTap: () =>
                                _pickWallet(wallets, isDestination: true),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    // 4x2 Quick category grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 6,
                        childAspectRatio: 0.95,
                      ),
                      itemCount: quickCategories.length +
                          (filteredCategories.length > 7 ? 1 : 0),
                      itemBuilder: (_, index) {
                        if (index == quickCategories.length) {
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                _showAllCategoriesPicker(filteredCategories),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: colors.subtleBorder
                                        .withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(
                                    Icons.grid_view_rounded,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Xem thêm',
                                  maxLines: 1,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          );
                        }
                        final cat = quickCategories[index];
                        final isSelected = cat.id == activeCategoryId;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              setState(() => _selectedCategoryId = cat.id),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CategoryIconBadge(
                                iconKey: cat.iconKey,
                                colorHex: cat.colorHex,
                                size: 42,
                                iconSize: 20,
                                isSelected: isSelected,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                cat.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isSelected
                                      ? IconRegistry.parseColor(cat.colorHex)
                                      : null,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],

                  const SizedBox(height: 10),
                  // Compact property chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (_type != 'transfer')
                        ActionChip(
                          avatar: Icon(
                            IconRegistry.getIcon(
                              activeWallet?.iconKey ?? 'wallet',
                            ),
                            size: 16,
                          ),
                          label: Text(activeWallet?.name ?? 'Chọn ví'),
                          onPressed: () =>
                              _pickWallet(wallets, isDestination: false),
                        ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                        ),
                        label: Text(
                          '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                        ),
                        onPressed: _pickDate,
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.edit_note_rounded,
                          size: 16,
                        ),
                        label: Text(
                          _noteCtrl.text.trim().isEmpty
                              ? (_tags.isEmpty
                                  ? 'Ghi chú / Tag'
                                  : '#${_tags.join(' #')}')
                              : _noteCtrl.text.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: _openNoteAndTagsDialog,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Custom Calculator Numpad
          CustomNumpad(
            onKeyTap: _onKeyTap,
            onBackspace: _onBackspace,
            onClear: _onClear,
            onEvaluate: _onEvaluate,
            onSubmit: () => _save(wallets, filteredCategories),
            hasOperator: MathEvaluator.hasOperator(_expression),
            submitColor: accentColor,
            isSaving: _isSaving,
            submitLabel: _isEditing ? 'Cập nhật' : 'Lưu',
          ),
        ],
      ),
    );
  }
}

class _WalletSelectorCard extends StatelessWidget {
  const _WalletSelectorCard({
    required this.label,
    required this.wallet,
    required this.onTap,
  });

  final String label;
  final WalletModel? wallet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.subtleBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            Row(
              children: [
                CategoryIconBadge(
                  iconKey: wallet?.iconKey ?? 'wallet',
                  colorHex: wallet?.colorHex ?? '#1E40AF',
                  size: 32,
                  iconSize: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    wallet?.name ?? 'Chọn ví',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
