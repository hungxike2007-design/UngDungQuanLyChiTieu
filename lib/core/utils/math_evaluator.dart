/// Bộ tính toán biểu thức số học an toàn cho Bàn phím máy tính nhanh.
/// Hỗ trợ `+`, `-`, `×` (`*`), `÷` (`/`), tuân thủ thứ tự nhân chia trước cộng trừ.
abstract final class MathEvaluator {
  static const int maxAllowedAmount = 999999999999; // 999 tỷ VND

  /// Đánh giá biểu thức và trả về số nguyên VND làm tròn, hoặc `null` nếu lỗi / <= 0 / vượt giới hạn.
  static int? evaluate(String rawExpression) {
    final normalized = rawExpression
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/');

    if (normalized.isEmpty) return null;

    // Loại bỏ toán tử thừa ở cuối nếu người dùng bấm "=" sớm
    var expr = normalized;
    while (expr.isNotEmpty && _isOperator(expr[expr.length - 1])) {
      expr = expr.substring(0, expr.length - 1);
    }
    if (expr.isEmpty) return null;

    try {
      final tokens = _tokenize(expr);
      if (tokens.isEmpty) return null;

      // Bước 1: Tính nhân và chia trước
      final numbers = <double>[];
      final ops = <String>[];

      var idx = 0;
      double current = double.parse(tokens[idx++]);
      while (idx < tokens.length) {
        final op = tokens[idx++];
        if (idx >= tokens.length) break;
        final next = double.parse(tokens[idx++]);
        if (op == '*') {
          current *= next;
        } else if (op == '/') {
          if (next == 0) return null;
          current /= next;
        } else {
          numbers.add(current);
          ops.add(op);
          current = next;
        }
      }
      numbers.add(current);

      // Bước 2: Tính cộng và trừ
      var result = numbers[0];
      for (var i = 0; i < ops.length; i++) {
        if (ops[i] == '+') {
          result += numbers[i + 1];
        } else if (ops[i] == '-') {
          result -= numbers[i + 1];
        }
      }

      if (result.isNaN || result.isInfinite) return null;
      final rounded = result.round();
      if (rounded <= 0 || rounded > maxAllowedAmount) return null;
      return rounded;
    } catch (_) {
      return null;
    }
  }

  static bool hasOperator(String expression) {
    return expression.contains('+') ||
        expression.contains('-') ||
        expression.contains('×') ||
        expression.contains('÷') ||
        expression.contains('*') ||
        expression.contains('/');
  }

  static bool _isOperator(String ch) =>
      ch == '+' || ch == '-' || ch == '*' || ch == '/';

  static List<String> _tokenize(String expr) {
    final tokens = <String>[];
    final buffer = StringBuffer();
    for (var i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if (_isOperator(ch)) {
        if (buffer.isEmpty && ch == '-' && tokens.isEmpty) {
          buffer.write(ch);
        } else {
          if (buffer.isEmpty) return [];
          tokens.add(buffer.toString());
          buffer.clear();
          tokens.add(ch);
        }
      } else if (RegExp(r'[0-9]').hasMatch(ch)) {
        buffer.write(ch);
      } else {
        return [];
      }
    }
    if (buffer.isNotEmpty) {
      tokens.add(buffer.toString());
    }
    return tokens;
  }
}
