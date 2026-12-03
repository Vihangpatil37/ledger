import 'money.dart';

/// Deterministic inline arithmetic evaluator for entry amounts (+, -, *, /, ×, ÷).
class AmountCalculator {
  AmountCalculator._();

  static final RegExp _operatorRegex = RegExp(r'[+\-*/×÷]');

  /// Returns true if [raw] contains at least one arithmetic operator.
  static bool hasOperator(String raw) => _operatorRegex.hasMatch(raw);

  /// Evaluates [raw] with standard precedence (* and / before + and -) and
  /// returns the result in integer paise, or `null` if invalid or out of range.
  static int? evaluateToPaise(String raw) {
    final normalized = raw
        .replaceAll(' ', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-');
    if (normalized.isEmpty) return null;

    // Fast path: plain number without operators uses strict Money.parsePaise.
    if (!hasOperator(normalized)) {
      return Money.tryParsePaise(normalized);
    }

    final tokens = _tokenize(normalized);
    if (tokens == null || tokens.isEmpty) return null;

    final value = _evaluateTokens(tokens);
    if (value == null || value.isNaN || value.isInfinite) return null;

    final paise = (value * 100).round();
    if (paise <= 0 || paise > Money.maxPaise) return null;
    return paise;
  }

  static List<String>? _tokenize(String expr) {
    final tokens = <String>[];
    final buf = StringBuffer();
    var expectNumber = true;

    for (var i = 0; i < expr.length; i++) {
      final ch = expr[i];
      final isDigitOrDot = (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) || ch == '.';

      if (isDigitOrDot) {
        buf.write(ch);
        expectNumber = false;
        continue;
      }

      if ((ch == '+' || ch == '-' || ch == '*' || ch == '/') && !expectNumber) {
        if (buf.isNotEmpty) {
          if (!_isValidNumber(buf.toString())) return null;
          tokens.add(buf.toString());
          buf.clear();
        }
        tokens.add(ch);
        expectNumber = true;
        continue;
      }

      return null;
    }

    if (buf.isEmpty || expectNumber) return null;
    if (!_isValidNumber(buf.toString())) return null;
    tokens.add(buf.toString());
    return tokens;
  }

  static bool _isValidNumber(String s) {
    if (s.isEmpty || s == '.') return false;
    final parts = s.split('.');
    if (parts.length > 2) return false;
    return double.tryParse(s) != null;
  }

  static double? _evaluateTokens(List<String> tokens) {
    // First pass: * and /
    final reduced = <dynamic>[double.parse(tokens[0])];
    for (var i = 1; i < tokens.length; i += 2) {
      final op = tokens[i];
      final rhs = double.parse(tokens[i + 1]);
      if (op == '*' || op == '/') {
        final lhs = reduced.removeLast() as double;
        if (op == '/') {
          if (rhs == 0) return null;
          reduced.add(lhs / rhs);
        } else {
          reduced.add(lhs * rhs);
        }
      } else {
        reduced.add(op);
        reduced.add(rhs);
      }
    }

    // Second pass: + and -
    var total = reduced[0] as double;
    for (var i = 1; i < reduced.length; i += 2) {
      final op = reduced[i] as String;
      final rhs = reduced[i + 1] as double;
      total = op == '+' ? total + rhs : total - rhs;
    }
    return total;
  }
}
