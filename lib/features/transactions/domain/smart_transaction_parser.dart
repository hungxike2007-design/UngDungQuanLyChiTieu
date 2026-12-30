import 'package:quanlychitieu_app/core/models/category_model.dart';
import 'package:quanlychitieu_app/core/models/wallet_model.dart';

/// Kết quả bóc tách từ câu tiếng Việt tự nhiên / giọng nói để điền sẵn vào QuickAddSheet.
class SmartTransactionDraft {
  const SmartTransactionDraft({
    required this.rawText,
    required this.type,
    this.amount,
    this.walletId,
    this.toWalletId,
    this.categoryId,
    this.transactionDate,
    this.note = '',
    this.tags = const [],
  });

  final String rawText;

  /// `'expense'` | `'income'` | `'transfer'`
  final String type;
  final int? amount;
  final String? walletId;
  final String? toWalletId;
  final String? categoryId;
  final DateTime? transactionDate;
  final String note;
  final List<String> tags;

  bool get hasAmount => amount != null && amount! > 0;
  bool get isEmpty => rawText.trim().isEmpty;
}

/// Bộ phân tích câu chi tiêu tiếng Việt tự nhiên thuần Dart (100% offline & unit-testable).
/// Hỗ trợ:
/// - 3 loại giao dịch: Chi tiêu, Thu nhập, Chuyển ví ("chuyển 2tr từ vietcombank sang momo").
/// - Số tiền dạng chữ số, viết tắt, tiếng lóng & giọng nói ("45k", "1tr5", "một triệu rưỡi", "5 chục", "2 xị").
/// - Ngày tương đối & cụ thể ("hôm qua", "hôm kia", "ngày 25/12").
/// - Khớp Ví & Danh mục động trên Firestore kèm suy luận theo nhóm loại ví (momo -> ewallet, vcb -> bank).
/// - Tách thẻ nhãn `#tag` và làm sạch ghi chú tự động.
abstract final class SmartTransactionParser {
  static const int _minAmount = 1000;
  static const int _maxAmount = 999999999999;

  /// Các câu mẫu gợi ý giúp demo 1 chạm ngay cả trên thiết bị không có micro.
  static const List<String> samplePrompts = [
    'Ăn phở sáng 45k ví momo',
    'Nhận lương 15tr vào vietcombank',
    'Chuyển 2 triệu từ ngân hàng sang tiền mặt',
    'Hôm qua cà phê 55k #ban-be',
    'Đổ xăng 100 nghìn bằng tiền mặt',
  ];

  static SmartTransactionDraft parse(
    String rawText, {
    List<WalletModel> wallets = const [],
    List<CategoryModel> categories = const [],
    DateTime? now,
  }) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return const SmartTransactionDraft(rawText: '', type: 'expense');
    }

    final refNow = now ?? DateTime.now();
    final activeWallets = wallets.where((w) => !w.isArchived).toList();
    final activeCategories = categories.where((c) => !c.isArchived).toList();

    var working = trimmed;

    // 1. Tách #tags
    final tagResult = _extractTags(working);
    working = tagResult.remaining;
    final tags = tagResult.tags;

    // 2. Tách ngày tháng trước để tránh nhầm ngày (vd 25/12) thành số tiền
    final dateResult = _extractDate(working, refNow);
    working = dateResult.remaining;
    final parsedDate = dateResult.date;

    // 3. Tách số tiền VND (chữ số, viết tắt, lóng & chữ nói tiếng Việt)
    final amountResult = _extractAmount(working);
    working = amountResult.remaining;
    final parsedAmount = amountResult.amount;

    // 4. Xác định loại giao dịch + tách ví (nguồn / đích)
    final fullNormalized = normalizeVi(trimmed);
    final transferMatch = _tryParseTransfer(
      working: working,
      fullNormalized: fullNormalized,
      wallets: activeWallets,
    );

    if (transferMatch != null) {
      return SmartTransactionDraft(
        rawText: trimmed,
        type: 'transfer',
        amount: parsedAmount,
        walletId: transferMatch.fromWalletId,
        toWalletId: transferMatch.toWalletId,
        transactionDate: parsedDate,
        note: _cleanNote(transferMatch.remaining),
        tags: tags,
      );
    }

    final type = _detectIncomeOrExpense(fullNormalized);

    // 5. Khớp ví nguồn cho Chi tiêu / Thu nhập
    final walletResult = _extractSingleWallet(working, activeWallets);
    working = walletResult.remaining;
    final walletId = walletResult.walletId;

    // 6. Khớp danh mục theo loại giao dịch
    final categoryId = _extractCategory(
      fullNormalized: fullNormalized,
      type: type,
      categories: activeCategories,
    );

    return SmartTransactionDraft(
      rawText: trimmed,
      type: type,
      amount: parsedAmount,
      walletId: walletId,
      categoryId: categoryId,
      transactionDate: parsedDate,
      note: _cleanNote(working),
      tags: tags,
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Tags
  // ---------------------------------------------------------------------------
  static ({List<String> tags, String remaining}) _extractTags(String input) {
    final regex = RegExp(r'#([a-zA-Z0-9\u00C0-\u1EF9_\-]+)');
    final tags = <String>[];
    final seen = <String>{};
    for (final m in regex.allMatches(input)) {
      final raw = m.group(1)?.trim() ?? '';
      if (raw.isEmpty) continue;
      final key = raw.toLowerCase();
      if (seen.add(key) && tags.length < 5) {
        tags.add(raw);
      }
    }
    final remaining = input.replaceAll(regex, ' ');
    return (tags: tags, remaining: remaining);
  }

  // ---------------------------------------------------------------------------
  // 2. Date extraction
  // ---------------------------------------------------------------------------
  static ({DateTime? date, String remaining}) _extractDate(
    String input,
    DateTime now,
  ) {
    DateTime buildDate(int y, int m, int d) {
      final maxDay = DateTime(y, m + 1, 0).day;
      return DateTime(y, m, d.clamp(1, maxDay), now.hour, now.minute);
    }

    // a) dd/MM/yyyy hoặc dd-MM-yyyy hoặc dd/MM
    final dmyRegex = RegExp(
      r'(?:(?:ngày|ngay|hôm|hom)\s+)?(?<!\d)(\d{1,2})[/\-](\d{1,2})(?:[/\-](20\d{2}))?(?!\d)',
      caseSensitive: false,
    );
    final dmyMatch = dmyRegex.firstMatch(input);
    if (dmyMatch != null) {
      final d = int.tryParse(dmyMatch.group(1)!);
      final mo = int.tryParse(dmyMatch.group(2)!);
      final y = dmyMatch.group(3) != null
          ? int.tryParse(dmyMatch.group(3)!)
          : now.year;
      if (d != null &&
          mo != null &&
          y != null &&
          mo >= 1 &&
          mo <= 12 &&
          d >= 1 &&
          d <= 31) {
        final remaining = _removeSpan(input, dmyMatch.start, dmyMatch.end);
        return (date: buildDate(y, mo, d), remaining: remaining);
      }
    }

    // b) yyyy-MM-dd
    final ymdRegex = RegExp(
      r'(?:(?:ngày|ngay)\s+)?(?<!\d)(20\d{2})[/\-](\d{1,2})[/\-](\d{1,2})(?!\d)',
      caseSensitive: false,
    );
    final ymdMatch = ymdRegex.firstMatch(input);
    if (ymdMatch != null) {
      final y = int.tryParse(ymdMatch.group(1)!);
      final mo = int.tryParse(ymdMatch.group(2)!);
      final d = int.tryParse(ymdMatch.group(3)!);
      if (d != null &&
          mo != null &&
          y != null &&
          mo >= 1 &&
          mo <= 12 &&
          d >= 1 &&
          d <= 31) {
        final remaining = _removeSpan(input, ymdMatch.start, ymdMatch.end);
        return (date: buildDate(y, mo, d), remaining: remaining);
      }
    }

    // c) "ngày 15" (trong tháng hiện tại)
    final dayOnlyRegex = RegExp(
      r'\b(?:ngày|ngay)\s+(\d{1,2})(?!\d|\s*(?:k|tr|triệu|trieu|nghìn|nghin|ngàn|ngan|đ|d|vnd))\b',
      caseSensitive: false,
    );
    final dayOnlyMatch = dayOnlyRegex.firstMatch(input);
    if (dayOnlyMatch != null) {
      final d = int.tryParse(dayOnlyMatch.group(1)!);
      if (d != null && d >= 1 && d <= 31) {
        final remaining =
            _removeSpan(input, dayOnlyMatch.start, dayOnlyMatch.end);
        return (date: buildDate(now.year, now.month, d), remaining: remaining);
      }
    }

    // d) Cụm từ tương đối (khớp trên chuỗi chuẩn hóa cùng độ dài ký tự)
    final norm = normalizeVi(input);
    const relativePhrases = [
      ('hom truoc nua', -2),
      ('hom kia', -2),
      ('bua kia', -2),
      ('toi hom qua', -1),
      ('chieu hom qua', -1),
      ('sang hom qua', -1),
      ('trua hom qua', -1),
      ('hom qua', -1),
      ('toi qua', -1),
      ('chieu qua', -1),
      ('sang qua', -1),
      ('trua qua', -1),
      ('hom nay', 0),
      ('sang nay', 0),
      ('trua nay', 0),
      ('chieu nay', 0),
      ('toi nay', 0),
    ];

    for (final entry in relativePhrases) {
      final m = _findWordPhrase(norm, entry.$1);
      if (m != null) {
        final target = now.add(Duration(days: entry.$2));
        final remaining = _removeSpan(input, m.start, m.end);
        return (
          date: DateTime(
            target.year,
            target.month,
            target.day,
            now.hour,
            now.minute,
          ),
          remaining: remaining,
        );
      }
    }

    return (date: null, remaining: input);
  }

  // ---------------------------------------------------------------------------
  // 3. Amount extraction (digits, Vietnamese shorthand, slang & spoken words)
  // ---------------------------------------------------------------------------
  static ({int? amount, String remaining}) _extractAmount(String input) {
    final norm = normalizeVi(input);

    // a) Dạng kết hợp tỷ: "1 tỷ 2", "1.5 tỷ", "1 tỷ rưỡi", "2ty5"
    final billionRegex = RegExp(
      r'(?<!\d)(\d+(?:[.,]\d+)?)\s*(?:ty|ti)(?:\s*(?:(ruoi)|(\d{1,3})))?(?![a-z\d])',
    );
    final bMatch = billionRegex.firstMatch(norm);
    if (bMatch != null) {
      final major = double.tryParse(bMatch.group(1)!.replaceAll(',', '.'));
      if (major != null) {
        var total = (major * 1000000000).round();
        if (bMatch.group(2) != null) {
          total += 500000000;
        } else if (bMatch.group(3) != null) {
          total += _parseSubUnit(bMatch.group(3)!, 1000000000);
        }
        if (_isValidAmount(total)) {
          return (
            amount: total,
            remaining: _removeSpan(input, bMatch.start, bMatch.end),
          );
        }
      }
    }

    // b) Dạng triệu / củ: "15tr", "1tr5", "1.5tr", "2 triệu rưỡi", "2 triệu 500 nghìn", "1 củ rưỡi"
    final millionRegex = RegExp(
      r'(?<!\d)(\d+(?:[.,]\d+)?)\s*(?:trieu|tr|cu)(?:\s*(?:(ruoi)|(\d{1,3})(?:\s*(?:k|nghin|ngan))?))?(?![a-z\d])',
    );
    final mMatch = millionRegex.firstMatch(norm);
    if (mMatch != null) {
      final major = double.tryParse(mMatch.group(1)!.replaceAll(',', '.'));
      if (major != null) {
        var total = (major * 1000000).round();
        if (mMatch.group(2) != null) {
          total += 500000;
        } else if (mMatch.group(3) != null) {
          total += _parseSubUnit(mMatch.group(3)!, 1000000);
        }
        if (_isValidAmount(total)) {
          return (
            amount: total,
            remaining: _removeSpan(input, mMatch.start, mMatch.end),
          );
        }
      }
    }

    // c) Dạng nghìn / k / cành: "45k", "45.5k", "45k5", "120 nghìn", "50 cành", "45 nghìn rưỡi"
    final thousandRegex = RegExp(
      r'(?<!\d)(\d+(?:[.,]\d+)?)\s*(?:nghin|ngan|canh|k)(?:\s*(?:(ruoi)|(\d{1,3})))?(?![a-z\d])',
    );
    final kMatch = thousandRegex.firstMatch(norm);
    if (kMatch != null) {
      final major = double.tryParse(kMatch.group(1)!.replaceAll(',', '.'));
      if (major != null) {
        var total = (major * 1000).round();
        if (kMatch.group(2) != null) {
          total += 500;
        } else if (kMatch.group(3) != null) {
          total += _parseSubUnit(kMatch.group(3)!, 1000);
        }
        if (_isValidAmount(total)) {
          return (
            amount: total,
            remaining: _removeSpan(input, kMatch.start, kMatch.end),
          );
        }
      }
    }

    // d) Tiếng lóng có chữ số: "5 chục" (50k), "2 xị" (200k), "3 lít" (300k)
    final slangDigitRegex = RegExp(
      r'(?<!\d)(\d+(?:[.,]\d+)?)\s*(chuc|xi|lit)(?:\s*(ruoi))?(?![a-z\d])',
    );
    final sMatch = slangDigitRegex.firstMatch(norm);
    if (sMatch != null) {
      final major = double.tryParse(sMatch.group(1)!.replaceAll(',', '.'));
      final unit = sMatch.group(2)!;
      final mult = switch (unit) {
        'chuc' => 10000,
        'xi' => 100000,
        'lit' => 100000,
        _ => 1000,
      };
      if (major != null) {
        var total = (major * mult).round();
        if (sMatch.group(3) != null) {
          total += mult ~/ 2;
        }
        if (_isValidAmount(total)) {
          return (
            amount: total,
            remaining: _removeSpan(input, sMatch.start, sMatch.end),
          );
        }
      }
    }

    // e) Số có phân tách hàng nghìn: "45.000", "1,250,000đ", "150.000 vnd"
    final sepRegex = RegExp(
      r'(?<!\d)(\d{1,3}(?:[.,]\d{3})+)(?:\s*(?:vnd|dong|d))?(?![a-z\d])',
    );
    final sepMatch = sepRegex.firstMatch(norm);
    if (sepMatch != null) {
      final digits = sepMatch.group(1)!.replaceAll(RegExp(r'[.,]'), '');
      final val = int.tryParse(digits);
      if (val != null && _isValidAmount(val)) {
        return (
          amount: val,
          remaining: _removeSpan(input, sepMatch.start, sepMatch.end),
        );
      }
    }

    // f) Số nguyên liền có hậu tố tiền tệ hoặc >= 1000 (tránh bắt năm 2020-2035 sau chữ "năm")
    final plainWithUnit = RegExp(
      r'(?<!\d)(\d{4,12})\s*(?:vnd|dong|d)(?![a-z\d])',
    );
    final pUnitMatch = plainWithUnit.firstMatch(norm);
    if (pUnitMatch != null) {
      final val = int.tryParse(pUnitMatch.group(1)!);
      if (val != null && _isValidAmount(val)) {
        return (
          amount: val,
          remaining: _removeSpan(input, pUnitMatch.start, pUnitMatch.end),
        );
      }
    }

    // g) Số tiếng Việt dạng chữ nói từ Speech-to-Text: "một triệu rưỡi", "hai trăm năm mươi nghìn", "năm chục"...
    final spokenResult = _extractSpokenVietnameseAmount(input, norm);
    if (spokenResult != null) {
      return spokenResult;
    }

    // h) Fallback số nguyên trần >= 1000 (vd "ăn phở 45000")
    final plainRegex = RegExp(r'(?<!\d)(\d{4,12})(?!\d)');
    for (final m in plainRegex.allMatches(norm)) {
      final val = int.tryParse(m.group(1)!);
      if (val == null || !_isValidAmount(val)) continue;
      // Bỏ qua năm (vd "nam 2026")
      final before = norm.substring(0, m.start).trimRight();
      if (val >= 2000 && val <= 2099 && before.endsWith('nam')) continue;
      return (
        amount: val,
        remaining: _removeSpan(input, m.start, m.end),
      );
    }

    return (amount: null, remaining: input);
  }

  /// Quy đổi phần lẻ viết tắt:
  /// - `1tr5` -> `5` ứng với `500.000` (1 chữ số = 1/10 đơn vị)
  /// - `1tr25` -> `25` ứng với `250.000` (2 chữ số = 1/100 đơn vị)
  /// - `1tr500` -> `500` ứng với `500.000` (3 chữ số = 1/1000 đơn vị)
  static int _parseSubUnit(String digits, int majorUnit) {
    final v = int.tryParse(digits) ?? 0;
    return switch (digits.length) {
      1 => v * (majorUnit ~/ 10),
      2 => v * (majorUnit ~/ 100),
      _ => v * (majorUnit ~/ 1000),
    };
  }

  static ({int amount, String remaining})? _extractSpokenVietnameseAmount(
    String original,
    String norm,
  ) {
    const numWords = {
      'khong': 0,
      'mot': 1,
      'hai': 2,
      'ba': 3,
      'bon': 4,
      'tu': 4,
      'nam': 5,
      'lam': 5,
      'nham': 5,
      'sau': 6,
      'bay': 7,
      'tam': 8,
      'chin': 9,
      'muoi': 10,
      'tram': 100,
      'linh': -1,
      'le': -1,
    };
    const scaleWords = {
      'ty': 1000000000,
      'ti': 1000000000,
      'trieu': 1000000,
      'cu': 1000000,
      'nghin': 1000,
      'ngan': 1000,
      'canh': 1000,
      'k': 1000,
      'chuc': 10000,
      'xi': 100000,
      'lit': 100000,
    };

    // Tokenize norm with exact character spans
    final tokenRegex = RegExp(r'[a-z]+|\d+');
    final tokens = tokenRegex.allMatches(norm).toList();
    if (tokens.isEmpty) return null;

    int? parseSmall(List<String> words) {
      if (words.isEmpty) return null;
      if (words.length == 1 && RegExp(r'^\d+$').hasMatch(words[0])) {
        return int.tryParse(words[0]);
      }

      var total = 0;
      var i = 0;
      while (i < words.length) {
        final w = words[i];
        if (w == 'linh' || w == 'le') {
          i++;
          continue;
        }
        if (w == 'muoi') {
          // "mười" đầu cụm = 10, "mươi" sau hàng chục đã xử lý bên dưới
          total += 10;
          i++;
          continue;
        }
        final val = numWords[w];
        if (val == null || val < 0) return null;

        if (i + 1 < words.length && words[i + 1] == 'tram') {
          total += val * 100;
          i += 2;
        } else if (i + 1 < words.length && words[i + 1] == 'muoi') {
          total += val * 10;
          i += 2;
        } else if (i == 0 &&
            words.length == 2 &&
            numWords.containsKey(words[1]) &&
            (numWords[words[1]] ?? -1) >= 1 &&
            (numWords[words[1]] ?? -1) <= 9 &&
            val >= 2 &&
            val <= 9) {
          // "bốn lăm" = 45, "hai lăm" = 25
          total += val * 10 + numWords[words[1]]!;
          i += 2;
        } else {
          total += val;
          i++;
        }
      }
      return total > 0 ? total : null;
    }

    // Quét chuỗi liên tiếp gồm từ số + đơn vị tiền tệ (phải có ít nhất 1 scaleWord)
    for (var start = 0; start < tokens.length; start++) {
      final firstWord = tokens[start].group(0)!;
      if (!numWords.containsKey(firstWord) &&
          !RegExp(r'^\d+$').hasMatch(firstWord)) {
        continue;
      }

      var total = 0;
      var hasScale = false;
      var lastScale = 0;
      var end = start;
      final buffer = <String>[];

      while (end < tokens.length) {
        final w = tokens[end].group(0)!;
        if (scaleWords.containsKey(w)) {
          final scale = scaleWords[w]!;
          final small = parseSmall(buffer);
          if (small == null) break;
          total += small * scale;
          hasScale = true;
          lastScale = scale;
          buffer.clear();
          end++;
          // Kiểm tra "rưỡi" ngay sau đơn vị (vd "một triệu rưỡi")
          if (end < tokens.length && tokens[end].group(0) == 'ruoi') {
            total += scale ~/ 2;
            end++;
          }
        } else if (numWords.containsKey(w) || RegExp(r'^\d+$').hasMatch(w)) {
          // Chặn "năm" đứng một mình trước năm dương lịch hoặc đầu câu không đi với đơn vị
          buffer.add(w);
          end++;
        } else {
          break;
        }
      }

      // Xử lý phần lẻ sau đơn vị lớn: vd "hai triệu năm" = 2.500.000, "hai triệu hai trăm" = 2.200.000
      if (hasScale && buffer.isNotEmpty) {
        final tail = parseSmall(buffer);
        if (tail != null) {
          if (lastScale == 1000000) {
            if (tail < 10) {
              total += tail * 100000;
            } else if (tail < 100) {
              total += tail * 10000;
            } else {
              total += tail * 1000;
            }
          } else if (lastScale == 1000000000) {
            if (tail < 10) {
              total += tail * 100000000;
            } else if (tail < 100) {
              total += tail * 10000000;
            } else {
              total += tail * 1000000;
            }
          } else {
            // Phần dư không phải tiền -> trả lại end
            end -= buffer.length;
          }
        } else {
          end -= buffer.length;
        }
      } else if (!hasScale) {
        continue;
      }

      if (hasScale && end > start && _isValidAmount(total)) {
        final charStart = tokens[start].start;
        final charEnd = tokens[end - 1].end;
        return (
          amount: total,
          remaining: _removeSpan(original, charStart, charEnd),
        );
      }
    }

    return null;
  }

  static bool _isValidAmount(int amount) =>
      amount >= _minAmount && amount <= _maxAmount;

  // ---------------------------------------------------------------------------
  // 4. Transfer & Type Detection
  // ---------------------------------------------------------------------------
  static ({
    String? fromWalletId,
    String? toWalletId,
    String remaining,
  })? _tryParseTransfer({
    required String working,
    required String fullNormalized,
    required List<WalletModel> wallets,
  }) {
    final normWork = normalizeVi(working);

    // Kiểm tra tín hiệu chuyển ví rõ ràng
    final hasTransferVerb = _containsAnyPhrase(fullNormalized, const [
      'chuyen vi',
      'chuyen tien',
      'chuyen khoan',
      'chuyen',
      'rut tien',
      'rut ',
      'nap tien',
      'nap vi',
      'nap ',
    ]);
    if (!hasTransferVerb) return null;

    // Tìm cấu trúc "từ <ví nguồn> sang/qua/tới/vào/về <ví đích>"
    final splitRegex = RegExp(
      r'\b(?:tu\s+)?(.+?)\s+(?:sang|qua|toi|ve|vao)\s+(.+)$',
    );
    final splitMatch = splitRegex.firstMatch(normWork);

    if (splitMatch != null) {
      final leftPart = splitMatch.group(1) ?? '';
      final rightPart = splitMatch.group(2) ?? '';

      final toMatch = _matchWalletInText(rightPart, wallets);
      final fromMatch = _matchWalletInText(leftPart, wallets);

      // Chỉ coi là transfer nếu vế đích KHỚP 1 ví (tránh "chuyển khoản trả tiền nhà")
      if (toMatch != null) {
        var fromId = fromMatch?.walletId;
        var toId = toMatch.walletId;

        // Nếu chỉ nói "rút 2tr về tiền mặt" -> tự chọn ví nguồn khác ví đích (ưu tiên bank)
        if (fromId == null || fromId == toId) {
          final fallbackFrom = wallets
                  .where((w) => w.id != toId && w.type == 'bank')
                  .firstOrNull ??
              wallets.where((w) => w.id != toId).firstOrNull;
          fromId = fallbackFrom?.id;
        }

        if (fromId != null && fromId == toId) {
          final altTo = wallets.where((w) => w.id != fromId).firstOrNull;
          toId = altTo?.id ?? toId;
        }

        // Xóa phần cụm ví nguồn/đích + động từ chuyển
        var cleaned = working;
        if (toMatch.span != null) {
          final rightOffset = splitMatch.start +
              normWork.substring(splitMatch.start).indexOf(rightPart);
          final absStart = rightOffset + toMatch.span!.start;
          final absEnd = rightOffset + toMatch.span!.end;
          cleaned = _removeSpan(cleaned, absStart, absEnd);
        }
        return (
          fromWalletId: fromId,
          toWalletId: toId != fromId ? toId : null,
          remaining: cleaned,
        );
      }
    }

    // Trường hợp nói ngắn: "rút tiền mặt 2tr" hoặc "chuyển ví"
    if (_containsAnyPhrase(fullNormalized, const ['rut tien mat', 'chuyen vi'])) {
      final cash = wallets.where((w) => w.type == 'cash').firstOrNull;
      final bank = wallets.where((w) => w.type == 'bank').firstOrNull;
      if (cash != null && bank != null && cash.id != bank.id) {
        return (
          fromWalletId: bank.id,
          toWalletId: cash.id,
          remaining: working,
        );
      }
    }

    return null;
  }

  static String _detectIncomeOrExpense(String fullNormalized) {
    // Ưu tiên kiểm tra cụm chi tiêu dễ nhầm trước ("trả nợ", "cho vay")
    if (_containsAnyPhrase(fullNormalized, const ['tra no', 'cho vay'])) {
      return 'expense';
    }

    const incomeKeywords = [
      'nhan luong',
      'tien luong',
      'luong thang',
      'luong',
      'thuong',
      'hoa hong',
      'thu nhap',
      'nhan tien',
      'tien ve',
      'duoc cho',
      'duoc tang',
      'hoan tien',
      'cashback',
      'lai suat',
      'tien lai',
      'co tuc',
      'freelance',
      'ban hang',
      'doanh thu',
      'thu no',
      'doi no',
      'khach tra',
      'bo me cho',
      'me cho',
      'ba cho',
      'li xi',
    ];

    if (_containsAnyPhrase(fullNormalized, incomeKeywords)) {
      // Ngoại lệ: "lì xì cho..." / "biếu lì xì" là chi tiêu
      if (fullNormalized.contains('li xi') &&
          (fullNormalized.contains('cho ') ||
              fullNormalized.contains('bieu') ||
              fullNormalized.contains('tang'))) {
        return 'expense';
      }
      return 'income';
    }
    return 'expense';
  }

  // ---------------------------------------------------------------------------
  // 5. Dynamic Wallet Matching + Type Alias Inference
  // ---------------------------------------------------------------------------
  static const Map<String, List<String>> _walletTypeAliases = {
    'ewallet': [
      'vi dien tu',
      'momo',
      'zalopay',
      'zalo pay',
      'vnpay',
      'vn pay',
      'shopeepay',
      'shopee pay',
      'viettelpay',
      'viettel money',
      'apple pay',
    ],
    'bank': [
      'tai khoan ngan hang',
      'ngan hang',
      'vietcombank',
      'vcb',
      'techcombank',
      'tcb',
      'mbbank',
      'mb bank',
      'mb',
      'bidv',
      'acb',
      'tpbank',
      'tp bank',
      'vpbank',
      'vp bank',
      'vietinbank',
      'agribank',
      'sacombank',
      'hdbank',
      'vib',
      'ocb',
      'shb',
      'seabank',
      'msb',
      'eximbank',
      'timo',
      'cake',
      'atm',
      'tai khoan',
      'chuyen khoan',
      'bank',
      'ck',
    ],
    'cash': [
      'vi tien mat',
      'tien mat',
      'tm',
    ],
    'credit': [
      'the tin dung',
      'tin dung',
      'mastercard',
      'quet the',
      'credit',
      'visa',
      'jcb',
    ],
    'saving': [
      'so tiet kiem',
      'tiet kiem',
      'heo dat',
    ],
  };

  /// Ánh xạ viết tắt phổ biến sang tên ngân hàng đầy đủ để ưu tiên khớp ví user tự đặt tên.
  static const Map<String, String> _bankAbbreviations = {
    'vcb': 'vietcombank',
    'tcb': 'techcombank',
    'mb': 'mbbank',
    'vtb': 'vietinbank',
    'tm': 'tien mat',
  };

  static ({String? walletId, String remaining}) _extractSingleWallet(
    String working,
    List<WalletModel> wallets,
  ) {
    if (wallets.isEmpty) return (walletId: null, remaining: working);

    final norm = normalizeVi(working);
    final match = _matchWalletInText(norm, wallets);
    if (match == null) return (walletId: null, remaining: working);

    var remaining = working;
    if (match.span != null) {
      // Xóa luôn giới từ đứng ngay trước tên ví (vd "ví momo", "vào vietcombank", "bằng tiền mặt")
      var start = match.span!.start;
      final before = norm.substring(0, start);
      final prepMatch = RegExp(
        r'(?:^|\s)(?:bang\s+vi|tu\s+vi|vao\s+vi|qua\s+vi|vi|bang|qua|tu|vao|the)\s*$',
      ).firstMatch(before);
      if (prepMatch != null) {
        start = prepMatch.start;
      }
      remaining = _removeSpan(working, start, match.span!.end);
    }

    return (walletId: match.walletId, remaining: remaining);
  }

  static ({String walletId, ({int start, int end})? span})? _matchWalletInText(
    String normText,
    List<WalletModel> wallets,
  ) {
    if (wallets.isEmpty || normText.trim().isEmpty) return null;

    // Ưu tiên 1: Khớp tên ví thật do người dùng đặt (sắp xếp theo độ dài giảm dần)
    final byLongestName = [...wallets]
      ..sort((a, b) => b.name.length.compareTo(a.name.length));
    for (final w in byLongestName) {
      final wNorm = normalizeVi(w.name);
      if (wNorm.length < 2) continue;
      final m = _findWordPhrase(normText, wNorm);
      if (m != null) {
        return (walletId: w.id, span: (start: m.start, end: m.end));
      }
    }

    // Ưu tiên 2: Khớp từ khóa/viết tắt thương hiệu -> tìm ví có tên tương ứng hoặc suy luận theo wallet.type
    for (final entry in _walletTypeAliases.entries) {
      final targetType = entry.key;
      for (final alias in entry.value) {
        final m = _findWordPhrase(normText, alias);
        if (m == null) continue;

        final expanded = _bankAbbreviations[alias] ?? alias;
        // 2a. Tìm ví thật có tên chứa tên đầy đủ (vd "vcb" -> ví tên "Vietcombank")
        final namedWallet = wallets
            .where((w) => normalizeVi(w.name).contains(expanded))
            .firstOrNull;
        if (namedWallet != null) {
          return (
            walletId: namedWallet.id,
            span: (start: m.start, end: m.end),
          );
        }

        // 2b. Suy luận theo nhóm loại ví (vd "momo" -> ví loại `ewallet`)
        final typedWallet =
            wallets.where((w) => w.type == targetType).firstOrNull;
        if (typedWallet != null) {
          return (
            walletId: typedWallet.id,
            span: (start: m.start, end: m.end),
          );
        }
      }
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // 6. Dynamic Category Matching + Vietnamese Keyword Dictionary
  // ---------------------------------------------------------------------------
  static const List<(String categoryId, List<String> keywords)>
      _expenseCategoryKeywords = [
    (
      'exp_coffee',
      [
        'ca phe',
        'cafe',
        'coffee',
        'tra sua',
        'sinh to',
        'nuoc ep',
        'highlands',
        'phuc long',
        'starbucks',
        'katina',
        'gong cha',
        'mixue',
        'matcha',
        'bac xiu',
        'tra dao',
        'tra chanh',
        'tra da',
        'do uong',
        'nuoc ngot',
      ],
    ),
    (
      'exp_housing',
      [
        'tien nha',
        'thue nha',
        'tien tro',
        'phong tro',
        'phi quan ly',
        'chung cu',
        'sua nha',
        'noi that',
        'dat coc nha',
      ],
    ),
    (
      'exp_bills',
      [
        'tien dien',
        'tien nuoc',
        'dien nuoc',
        'wifi',
        'internet',
        'cuoc dien thoai',
        'nap dien thoai',
        'nap the',
        'hoa don',
        'viettel',
        'vnpt',
        'fpt',
        'evn',
        'tien rac',
        'doi gas',
        'tien mang',
        '4g',
        '5g',
      ],
    ),
    (
      'exp_transport',
      [
        'do xang',
        'xang',
        'grab',
        'xanh sm',
        'gojek',
        'taxi',
        'xe om',
        'gui xe',
        'bai xe',
        've xe',
        'xe buyt',
        've may bay',
        'sua xe',
        'rua xe',
        'thay nhot',
        'bao duong xe',
        'cau duong',
        'di chuyen',
      ],
    ),
    (
      'exp_grocery',
      [
        'sieu thi',
        'di cho',
        'winmart',
        'vinmart',
        'bach hoa xanh',
        'coopmart',
        'aeon',
        'big c',
        'lotte mart',
        'circle k',
        'gs25',
        'ministop',
        'tap hoa',
        'mua rau',
        'mua thit',
        'trai cay',
        'thuc pham',
      ],
    ),
    (
      'exp_health',
      [
        'nha thuoc',
        'mua thuoc',
        'thuoc',
        'pharmacity',
        'long chau',
        'an khang',
        'kham benh',
        'benh vien',
        'phong kham',
        'nha khoa',
        'bac si',
        'xet nghiem',
        'tap gym',
        'gym',
        'the thao',
        'suc khoe',
        'vitamin',
      ],
    ),
    (
      'exp_education',
      [
        'hoc phi',
        'mua sach',
        'sach',
        'khoa hoc',
        'tieng anh',
        'ielts',
        'hoc them',
        'giao duc',
        'udemy',
        'coursera',
        'van phong pham',
        'in an',
      ],
    ),
    (
      'exp_entertainment',
      [
        'xem phim',
        'cgv',
        'lotte cinema',
        'galaxy',
        'karaoke',
        'nap game',
        'game',
        'netflix',
        'spotify',
        'youtube',
        'du lich',
        'khach san',
        'homestay',
        'bida',
        'bowling',
        'giai tri',
        'cong vien',
      ],
    ),
    (
      'exp_gifts',
      [
        'mung cuoi',
        'dam cuoi',
        'tien mung',
        'tang qua',
        'mua qua',
        'hieu hi',
        'sinh nhat',
        'li xi',
        'bieu',
        'tu thien',
        'quyen gop',
        'hoa tuoi',
      ],
    ),
    (
      'exp_shopping',
      [
        'mua sam',
        'quan ao',
        'giay',
        'dep',
        'tui xach',
        'my pham',
        'shopee',
        'lazada',
        'tiki',
        'tiktok shop',
        'uniqlo',
        'zara',
        'tai nghe',
        'phu kien',
        'dong ho',
        'mua do',
      ],
    ),
    (
      'exp_food',
      [
        'an sang',
        'an trua',
        'an toi',
        'an vat',
        'an uong',
        'pho',
        'bun',
        'com',
        'hu tieu',
        'banh mi',
        'banh cuon',
        'xoi',
        'chao',
        'lau',
        'nuong',
        'nhau',
        'bia',
        'pizza',
        'ga ran',
        'kfc',
        'jollibee',
        'lotteria',
        'sushi',
        'buffet',
        'quan an',
        'nha hang',
        'do an',
        'an',
      ],
    ),
  ];

  static const List<(String categoryId, List<String> keywords)>
      _incomeCategoryKeywords = [
    ('inc_salary', ['nhan luong', 'tien luong', 'luong']),
    ('inc_bonus', ['thuong', 'hoa hong', 'bonus']),
    ('inc_business', ['ban hang', 'doanh thu', 'freelance', 'du an', 'kinh doanh', 'khach tra']),
    ('inc_invest', ['lai suat', 'tien lai', 'co tuc', 'chung khoan', 'dau tu', 'tien loi']),
    ('inc_other', ['hoan tien', 'cashback', 'duoc cho', 'duoc tang', 'thu no', 'doi no', 'li xi']),
  ];

  static String? _extractCategory({
    required String fullNormalized,
    required String type,
    required List<CategoryModel> categories,
  }) {
    final matchingCats = categories.where((c) => c.type == type).toList();
    if (matchingCats.isEmpty) return null;

    // Ưu tiên 1: Khớp trực tiếp tên danh mục thật của người dùng (kể cả danh mục tùy chỉnh)
    final byLongestName = [...matchingCats]
      ..sort((a, b) => b.name.length.compareTo(a.name.length));
    for (final cat in byLongestName) {
      final cNorm = normalizeVi(cat.name);
      if (cNorm.length < 2) continue;
      if (_findWordPhrase(fullNormalized, cNorm) != null) {
        return cat.id;
      }
    }

    // Ưu tiên 2: Từ điển từ khóa tiếng Việt theo nhóm danh mục chuẩn
    final dict =
        type == 'income' ? _incomeCategoryKeywords : _expenseCategoryKeywords;
    for (final entry in dict) {
      if (_containsAnyPhrase(fullNormalized, entry.$2)) {
        final found = matchingCats.where((c) => c.id == entry.$1).firstOrNull;
        if (found != null) return found.id;
      }
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  static String _cleanNote(String raw) {
    var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Bỏ dấu câu / giới từ thừa ở đầu hoặc cuối sau khi rút gọn số tiền & ví
    s = s.replaceAll(RegExp(r'^[,.\-:;]+|[,.\-:;]+$'), '').trim();
    s = s.replaceAll(
      RegExp(
        r'\s+(?:vào|vao|từ|tu|bằng|bang|qua|ví|vi|sang|tới|toi|về|ve|ở|o|tại|tai|lúc|luc)$',
        caseSensitive: false,
      ),
      '',
    ).trim();
    s = s.replaceAll(
      RegExp(
        r'^(?:vào|vao|từ|tu|bằng|bang|qua|ví|vi)\s+',
        caseSensitive: false,
      ),
      '',
    ).trim();
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }

  static String _removeSpan(String input, int start, int end) {
    final safeStart = start.clamp(0, input.length);
    final safeEnd = end.clamp(safeStart, input.length);
    return '${input.substring(0, safeStart)} ${input.substring(safeEnd)}';
  }

  static Match? _findWordPhrase(String normText, String phrase) {
    final escaped = RegExp.escape(phrase.trim());
    if (escaped.isEmpty) return null;
    final regex = RegExp('(?<![a-z0-9])$escaped(?![a-z0-9])');
    return regex.firstMatch(normText);
  }

  static bool _containsAnyPhrase(String normText, List<String> phrases) {
    for (final p in phrases) {
      if (_findWordPhrase(normText, p) != null) return true;
    }
    return false;
  }

  /// Chuẩn hóa tiếng Việt về chữ thường không dấu (giữ nguyên độ dài 1-1 với chuỗi gốc
  /// để vị trí start/end khớp chính xác khi cắt chuỗi).
  static String normalizeVi(String input) {
    final lower = input.toLowerCase();
    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buffer.write(_viMap[ch] ?? ch);
    }
    return buffer.toString();
  }

  static const Map<String, String> _viMap = {
    'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
    'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
    'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
    'đ': 'd',
    'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
    'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
    'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
    'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
    'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
    'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
    'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
    'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
  };
}
