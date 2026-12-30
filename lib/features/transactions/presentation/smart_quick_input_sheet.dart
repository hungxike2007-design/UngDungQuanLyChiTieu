import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quanlychitieu_app/app/theme/app_colors.dart';
import 'package:quanlychitieu_app/app/theme/app_typography.dart';
import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';
import 'package:quanlychitieu_app/core/providers/app_providers.dart';
import 'package:quanlychitieu_app/core/utils/currency_formatter.dart';
import 'package:quanlychitieu_app/core/utils/date_range_helper.dart';
import 'package:quanlychitieu_app/core/widgets/category_icon_badge.dart';
import 'package:quanlychitieu_app/features/transactions/data/speech_input_service.dart';
import 'package:quanlychitieu_app/features/transactions/domain/smart_transaction_parser.dart';

/// Mở bottom sheet Nhập nhanh bằng Giọng nói / Câu tiếng Việt tự nhiên.
/// Trả về [SmartTransactionDraft] khi người dùng bấm "Điền vào form", hoặc `null` nếu hủy.
Future<SmartTransactionDraft?> showSmartQuickInputSheet(
  BuildContext context, {
  bool autoStartListening = false,
}) {
  return showModalBottomSheet<SmartTransactionDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => SmartQuickInputSheet(
      autoStartListening: autoStartListening,
    ),
  );
}

class SmartQuickInputSheet extends ConsumerStatefulWidget {
  const SmartQuickInputSheet({
    super.key,
    this.autoStartListening = false,
  });

  final bool autoStartListening;

  @override
  ConsumerState<SmartQuickInputSheet> createState() =>
      _SmartQuickInputSheetState();
}

class _SmartQuickInputSheetState extends ConsumerState<SmartQuickInputSheet>
    with SingleTickerProviderStateMixin {
  final _speechService = SpeechInputService();
  final _textCtrl = TextEditingController();
  late final AnimationController _pulseCtrl;

  bool _isInitializing = true;
  bool _speechAvailable = false;
  bool _isListening = false;
  double _soundLevel = 0.0;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _initSpeech();
  }

  @override
  void dispose() {
    _speechService.cancel();
    _pulseCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    final available = await _speechService.init(
      onListeningChanged: (listening) {
        if (!mounted) return;
        setState(() {
          _isListening = listening;
          if (!listening) _soundLevel = 0.0;
        });
        if (listening) {
          _pulseCtrl.repeat(reverse: true);
        } else {
          _pulseCtrl.stop();
          _pulseCtrl.reset();
        }
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() => _statusMessage = msg);
      },
    );

    if (!mounted) return;
    setState(() {
      _isInitializing = false;
      _speechAvailable = available;
      if (!available) {
        _statusMessage =
            'Thiết bị hiện chưa bật dịch vụ giọng nói. Bạn vẫn có thể gõ câu tiếng Việt hoặc bấm câu mẫu bên dưới.';
      }
    });

    if (available && widget.autoStartListening) {
      await _toggleListening();
    }
  }

  Future<void> _toggleListening() async {
    HapticFeedback.selectionClick();
    if (_isListening) {
      await _speechService.stop();
      return;
    }

    if (!_speechAvailable) {
      setState(() {
        _statusMessage =
            'Micro / nhận dạng giọng nói chưa khả dụng trên thiết bị này. Bạn hãy gõ câu trực tiếp bên dưới.';
      });
      return;
    }

    setState(() => _statusMessage = null);
    final started = await _speechService.startListening(
      onResult: (words) {
        if (!mounted) return;
        setState(() {
          _textCtrl.value = TextEditingValue(
            text: words,
            selection: TextSelection.collapsed(offset: words.length),
          );
        });
      },
      onSoundLevel: (level) {
        if (!mounted) return;
        // Chuẩn hóa mức âm lượng về 0.0..1.0 cho vòng tròn hiệu ứng
        final normalized = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
        setState(() => _soundLevel = normalized);
      },
    );

    if (!started && mounted) {
      setState(() {
        _statusMessage =
            'Không thể khởi động Micro. Bạn hãy gõ câu trực tiếp bên dưới nhé.';
      });
    }
  }

  Future<void> _applySample(String sample) async {
    if (_isListening) {
      await _speechService.stop();
    }
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _statusMessage = null;
      _textCtrl.value = TextEditingValue(
        text: sample,
        selection: TextSelection.collapsed(offset: sample.length),
      );
    });
  }

  Future<void> _applyDraft(SmartTransactionDraft draft) async {
    if (_isListening) {
      await _speechService.stop();
    }
    if (mounted) {
      Navigator.pop(context, draft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final wallets = ref.watch(activeWalletsProvider);
    final categories = ref.watch(activeCategoriesProvider);
    final walletsMap = ref.watch(walletsMapProvider);
    final categoriesMap = ref.watch(categoriesMapProvider);

    final draft = SmartTransactionParser.parse(
      _textCtrl.text,
      wallets: wallets,
      categories: categories,
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.mic_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nhập nhanh bằng Giọng nói',
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          'Nói hoặc gõ câu tiếng Việt tự nhiên',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Animated Mic Control
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _isInitializing ? null : _toggleListening,
                      child: AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (_, child) {
                          final ringScale = _isListening
                              ? 1.0 + (_pulseCtrl.value * 0.18) + (_soundLevel * 0.16)
                              : 1.0;
                          final activeColor = _isListening
                              ? colors.expense
                              : (_speechAvailable
                                  ? theme.colorScheme.primary
                                  : colors.textSecondary);
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.scale(
                                scale: ringScale,
                                child: Container(
                                  width: 78,
                                  height: 78,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: activeColor.withValues(
                                      alpha: _isListening ? 0.18 : 0.08,
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: 62,
                                height: 62,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: activeColor,
                                  boxShadow: [
                                    BoxShadow(
                                      color: activeColor.withValues(alpha: 0.35),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: _isInitializing
                                    ? const Padding(
                                        padding: EdgeInsets.all(18),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        _isListening
                                            ? Icons.stop_rounded
                                            : (_speechAvailable
                                                ? Icons.mic_rounded
                                                : Icons.mic_off_rounded),
                                        color: Colors.white,
                                        size: 30,
                                      ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isListening
                          ? 'Đang nghe tiếng Việt... Bấm để dừng'
                          : (_speechAvailable
                              ? 'Chạm Micro để nói (VD: "ăn phở 45k ví momo")'
                              : 'Gõ câu tiếng Việt hoặc chọn câu mẫu bên dưới'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _isListening
                            ? colors.expense
                            : colors.textSecondary,
                        fontWeight:
                            _isListening ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: colors.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Natural language TextField
              TextField(
                controller: _textCtrl,
                minLines: 2,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText:
                      'VD: ăn phở sáng 45k ví momo, nhận lương 15tr vào vietcombank...',
                  prefixIcon: const Icon(Icons.auto_awesome_rounded, size: 20),
                  suffixIcon: _textCtrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Xóa câu',
                          onPressed: () => setState(() => _textCtrl.clear()),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
              ),

              // Live Parsed Preview
              if (!draft.isEmpty) ...[
                const SizedBox(height: 12),
                _LiveParsedPreviewCard(
                  draft: draft,
                  walletsMap: walletsMap,
                  categoriesMap: categoriesMap,
                ),
              ],

              // Sample prompts for 1-tap demo
              const SizedBox(height: 12),
              Text(
                'Câu mẫu thử nhanh',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: SmartTransactionParser.samplePrompts
                    .map(
                      (sample) => ActionChip(
                        avatar: Icon(
                          Icons.bolt_rounded,
                          size: 15,
                          color: theme.colorScheme.primary,
                        ),
                        label: Text(
                          sample,
                          style: theme.textTheme.labelSmall,
                        ),
                        onPressed: () => _applySample(sample),
                      ),
                    )
                    .toList(),
              ),

              const SizedBox(height: 16),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: draft.isEmpty ? null : () => _applyDraft(draft),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Điền vào form'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveParsedPreviewCard extends StatelessWidget {
  const _LiveParsedPreviewCard({
    required this.draft,
    required this.walletsMap,
    required this.categoriesMap,
  });

  final SmartTransactionDraft draft;
  final Map<String, WalletModel> walletsMap;
  final Map<String, CategoryModel> categoriesMap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);

    final (typeLabel, accentColor, typeIcon) = switch (draft.type) {
      'income' => ('Thu nhập', colors.income, Icons.south_west_rounded),
      'transfer' => ('Chuyển ví', colors.transfer, Icons.swap_horiz_rounded),
      _ => ('Chi tiêu', colors.expense, Icons.north_east_rounded),
    };

    final wallet =
        draft.walletId != null ? walletsMap[draft.walletId] : null;
    final toWallet =
        draft.toWalletId != null ? walletsMap[draft.toWalletId] : null;
    final category =
        draft.categoryId != null ? categoriesMap[draft.categoryId] : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top line: Type badge + Amount
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(typeIcon, size: 14, color: accentColor),
                    const SizedBox(width: 4),
                    Text(
                      typeLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (draft.hasAmount)
                Text(
                  CurrencyFormatter.formatSignedByType(
                    draft.amount!,
                    draft.type,
                  ),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                )
              else
                Text(
                  'Chưa thấy số tiền',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Parsed attribute pills
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (draft.type == 'transfer') ...[
                _InfoBadge(
                  icon: Icons.account_balance_wallet_outlined,
                  label:
                      '${wallet?.name ?? 'Ví nguồn'} → ${toWallet?.name ?? 'Ví đích'}',
                ),
              ] else ...[
                if (category != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.cardBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.subtleBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CategoryIconBadge(
                          iconKey: category.iconKey,
                          colorHex: category.colorHex,
                          size: 20,
                          iconSize: 12,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          category.name,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (wallet != null)
                  _InfoBadge(
                    icon: Icons.account_balance_wallet_outlined,
                    label: wallet.name,
                  ),
              ],
              if (draft.transactionDate != null)
                _InfoBadge(
                  icon: Icons.calendar_today_rounded,
                  label: DateRangeHelper.formatDayHeader(
                    draft.transactionDate!,
                  ),
                ),
              if (draft.note.isNotEmpty)
                _InfoBadge(
                  icon: Icons.notes_rounded,
                  label: draft.note,
                ),
              for (final tag in draft.tags)
                _InfoBadge(
                  icon: Icons.tag_rounded,
                  label: '#$tag',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.subtleBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.textSecondary),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}
