/// Kết quả trích xuất từ ảnh hóa đơn (chạy hoàn toàn trên thiết bị).
class ReceiptParseResult {
  const ReceiptParseResult({
    this.amount,
    this.date,
    this.merchantName,
    this.suggestedCategoryId,
    required this.rawText,
  });

  final int? amount;
  final DateTime? date;
  final String? merchantName;
  final String? suggestedCategoryId;
  final String rawText;
}

/// Bộ phân tích văn bản hóa đơn tiếng Việt thuần Dart (100% unit-testable, chạy offline).
/// Nhận diện tổng tiền VND, ngày hóa đơn, tên cửa hàng và gợi ý danh mục phù hợp.
abstract final class ReceiptTextParser {
  static const int _minAmount = 1000;
  static const int _maxAmount = 999999999999;

  static final List<String> _totalKeywords = [
    'tong cong',
    'tong tien',
    'thanh tien',
    'tong thanh toan',
    'phai thanh toan',
    'khach phai tra',
    'so tien',
    'grand total',
    'total amount',
    'total',
    'tong',
    'cong',
  ];

  static final List<String> _ignoreLineKeywords = [
    'mst',
    'ma so thue',
    'sdt',
    'dien thoai',
    'hotline',
    'tel',
    'phone',
    'hoa don so',
    'so hd',
    'ma gd',
    'stk',
    'barcode',
    'tien thoi',
    'tien thua',
    'tien khach dua',
    'khach dua',
    'change',
  ];

  static ReceiptParseResult parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final amount = _extractTotalAmount(lines);
    final date = _extractDate(rawText);
    final merchant = _extractMerchantName(lines);
    final suggestedCategory = _suggestCategory(rawText);

    return ReceiptParseResult(
      amount: amount,
      date: date,
      merchantName: merchant,
      suggestedCategoryId: suggestedCategory,
      rawText: rawText,
    );
  }

  static int? _extractTotalAmount(List<String> lines) {
    // Ưu tiên 1: Tìm dòng chứa từ khóa tổng tiền (quét từ dưới lên vì tổng thường ở cuối hóa đơn)
    for (var i = lines.length - 1; i >= 0; i--) {
      final line = lines[i];
      final normalized = _normalizeVi(line);
      if (_containsAny(normalized, _ignoreLineKeywords)) continue;
      if (_containsAny(normalized, _totalKeywords)) {
        final onSameLine = _extractAmountsFromLine(line);
        if (onSameLine.isNotEmpty) {
          return onSameLine.reduce((a, b) => a > b ? a : b);
        }
        // Trường hợp số tiền nằm ngay dòng kế tiếp sau chữ "TỔNG CỘNG"
        if (i + 1 < lines.length) {
          final nextAmounts = _extractAmountsFromLine(lines[i + 1]);
          if (nextAmounts.isNotEmpty) {
            return nextAmounts.reduce((a, b) => a > b ? a : b);
          }
        }
      }
    }

    // Ưu tiên 2: Fallback lấy số tiền VND lớn nhất hợp lý (bỏ qua dòng SĐT / mã số thuế / tiền thối)
    final candidates = <int>[];
    for (final line in lines) {
      final normalized = _normalizeVi(line);
      if (_containsAny(normalized, _ignoreLineKeywords)) continue;
      candidates.addAll(_extractAmountsFromLine(line));
    }
    if (candidates.isEmpty) return null;
    candidates.sort();
    return candidates.last;
  }

  static List<int> _extractAmountsFromLine(String line) {
    final results = <int>[];

    // Dạng viết tắt "45k", "120k"
    final kRegex = RegExp(r'(?<!\d)(\d{1,5})\s?[kK](?!\w)');
    for (final m in kRegex.allMatches(line)) {
      final v = int.tryParse(m.group(1)!);
      if (v != null) {
        final vnd = v * 1000;
        if (vnd >= _minAmount && vnd <= _maxAmount) results.add(vnd);
      }
    }

    // Dạng số tiền phân tách dấu chấm hoặc phẩy: 45.000, 1,250,000, 150.000đ, 150.000 VND
    final sepRegex = RegExp(
      r'(?<!\d)(\d{1,3}(?:[.,]\d{3})+)(?:\s?(?:d|đ|vnd|vnđ))?(?!\d)',
      caseSensitive: false,
    );
    for (final m in sepRegex.allMatches(line)) {
      final digits = m.group(1)!.replaceAll(RegExp(r'[.,]'), '');
      final v = int.tryParse(digits);
      if (v != null && v >= _minAmount && v <= _maxAmount) {
        results.add(v);
      }
    }

    // Dạng số nguyên liền có hậu tố tiền tệ: 45000đ, 150000 VND
    final suffixRegex = RegExp(
      r'(?<!\d)(\d{4,12})\s?(?:đ|vnd|vnđ)\b',
      caseSensitive: false,
    );
    for (final m in suffixRegex.allMatches(line)) {
      final v = int.tryParse(m.group(1)!);
      if (v != null && v >= _minAmount && v <= _maxAmount) {
        results.add(v);
      }
    }

    return results;
  }

  static DateTime? _extractDate(String rawText) {
    // dd/MM/yyyy hoặc dd-MM-yyyy
    final dmy = RegExp(r'(?<!\d)(\d{1,2})[/\-](\d{1,2})[/\-](20\d{2})(?!\d)');
    final m1 = dmy.firstMatch(rawText);
    if (m1 != null) {
      final d = int.tryParse(m1.group(1)!);
      final mo = int.tryParse(m1.group(2)!);
      final y = int.tryParse(m1.group(3)!);
      if (d != null && mo != null && y != null && mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, mo, d);
      }
    }

    // yyyy-MM-dd
    final ymd = RegExp(r'(?<!\d)(20\d{2})[/\-](\d{1,2})[/\-](\d{1,2})(?!\d)');
    final m2 = ymd.firstMatch(rawText);
    if (m2 != null) {
      final y = int.tryParse(m2.group(1)!);
      final mo = int.tryParse(m2.group(2)!);
      final d = int.tryParse(m2.group(3)!);
      if (d != null && mo != null && y != null && mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, mo, d);
      }
    }
    return null;
  }

  static String? _extractMerchantName(List<String> lines) {
    for (final line in lines.take(4)) {
      final normalized = _normalizeVi(line);
      if (line.length < 3 || line.length > 48) continue;
      if (normalized.contains('hoa don') ||
          normalized.contains('phieu tinh tien') ||
          normalized.contains('receipt')) {
        continue;
      }
      // Bỏ qua dòng toàn số / ngày / SĐT
      if (!RegExp(r'[a-zA-Z]').hasMatch(normalized)) continue;
      return line;
    }
    return null;
  }

  static String? _suggestCategory(String rawText) {
    final n = _normalizeVi(rawText);
    if (_containsAny(n, ['highlands', 'phuc long', 'starbucks', 'the coffee', 'katina', 'cafe', 'ca phe', 'tra sua', 'gong cha'])) {
      return 'exp_coffee';
    }
    if (_containsAny(n, ['winmart', 'vinmart', 'coopmart', 'bach hoa xanh', 'big c', 'go!', 'aeon', 'lotte mart', 'sieu thi', 'circle k', 'gs25', 'ministop'])) {
      return 'exp_grocery';
    }
    if (_containsAny(n, ['petrolimex', 'pvoil', 'xang', 'grab', 'be ', 'xanh sm', 'gojek', 'gui xe', 'bai xe'])) {
      return 'exp_transport';
    }
    if (_containsAny(n, ['pharmacity', 'long chau', 'an khang', 'nha thuoc', 'benh vien', 'phong kham'])) {
      return 'exp_health';
    }
    if (_containsAny(n, ['evn', 'dien luc', 'cap nuoc', 'fpt', 'viettel', 'vnpt', 'internet'])) {
      return 'exp_bills';
    }
    if (_containsAny(n, ['cgv', 'lotte cinema', 'galaxy', 'bhd', 'karaoke', 'game'])) {
      return 'exp_entertainment';
    }
    if (_containsAny(n, ['nha hang', 'quan an', 'pho ', 'bun ', 'com ', 'pizza', 'kfc', 'jollibee', 'lotteria', 'gogi', 'kichi', 'lau '])) {
      return 'exp_food';
    }
    return null;
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  static String _normalizeVi(String input) {
    var s = input.toLowerCase();
    const replacements = {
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
    replacements.forEach((k, v) => s = s.replaceAll(k, v));
    return s;
  }
}
