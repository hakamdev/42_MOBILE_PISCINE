import 'package:flutter/material.dart';

import 'package:math_expressions/math_expressions.dart';

class CalculatorEngine extends ChangeNotifier {
  /// Private fields
  static const String _SYMBOLS = "+-x/";
  static const String _DIGITS = "0123456789.";
  String _valueLiteral = "";
  String _result = "";
  final GrammarParser _parser = GrammarParser();
  final RealEvaluator _evaluator = RealEvaluator();

  /// Public getters
  String get result => _result;

  String get valueLiteral => _valueLiteral;

  /// Public methods
  void clear() {
    _valueLiteral = "";
    _result = "";
    notifyListeners();
  }

  void backspace() {
    if (_valueLiteral.isEmpty) return;
    final trimmed = _valueLiteral.trimRight();
    final newValue = trimmed.substring(0, trimmed.length - 1);
    _valueLiteral = newValue;
    _result = "";
    notifyListeners();
  }

  void appendDigit(String char) {
    _valueLiteral += char;
    _result = "";
    notifyListeners();
  }

  void appendOperator(String op) {
    final lastChar = valueLiteral.trimRight().characters.lastOrNull;

    if (lastChar != null) {
      if (_DIGITS.contains(lastChar)) {
        _valueLiteral += " $op ";
      } else if (_SYMBOLS.contains(lastChar)) {
        if (op == "-" && valueLiteral.characters.last == " ") {
          _valueLiteral += " $op";
        }
      }
    } else if (op == "-") {
      _valueLiteral += " $op";
    }
    _result = "";
    notifyListeners();
  }

  void calculate() {
    /// Protections against empty string
    if (_valueLiteral.trim().isEmpty) return;

    /// Protection against last char being an operator
    if (!_checkSyntaxErrors()) return;

    /// Protection against a single number in valueLiteral
    final units = _valueLiteral.split(" ").where((u) => u.isNotEmpty);
    if (units.length < 3) return;

    /// Convert displayed expression into math_expressions syntax.
    /// Unary minus (e.g. "43 x -23") is supported natively by the parser.
    final expression = _valueLiteral.replaceAll("x", "*").replaceAll(" ", "");

    final num value;
    try {
      value = _evaluator.evaluate(_parser.parse(expression));
    } catch (_) {
      return _updateResultWithError("Syntax Error");
    }

    /// math_expressions returns Infinity/NaN on division by zero
    if (value.isInfinite || value.isNaN) {
      return _updateResultWithError("Error: Division by zero");
    }

    _convertNumberToScientificNotationIfNeeded(value);
  }

  /// Private methods
  void _updateResult(String res) {
    _result = res;
    notifyListeners();
  }

  void _updateResultAndRemoveDecimalPointsIfZero(String res) {
    final parts = res.trim().split(".");
    _result = parts.firstOrNull ?? "";

    final decimalPoints = parts.lastOrNull;
    if (parts.length > 1 && decimalPoints != null && decimalPoints.isNotEmpty) {
      if (!decimalPoints.characters.every((c) => c == "0")) {
        _result += ".";
        _result += decimalPoints;
      }
    }
    notifyListeners();
  }

  void _convertNumberToScientificNotationIfNeeded(num? number) {
    if (number == null) return _updateResult("");

    /// Round to 15 significant digits (reliable precision of a double)
    /// to hide floating-point artifacts, e.g. 9.999999999999999e+39 -> 1e+40
    /// and 0.30000000000000004 -> 0.3
    number = double.parse(number.toStringAsPrecision(15));

    if (number.abs() > 1000000000000000) {
      return _updateResult(number.toStringAsExponential());
    }
    return _updateResultAndRemoveDecimalPointsIfZero("$number");
  }

  void _updateResultWithError(String error) {
    _result = error;
    notifyListeners();
  }

  bool _checkSyntaxErrors() {
    final lastChar = _valueLiteral.trimRight().characters.lastOrNull;
    if (lastChar != null && _SYMBOLS.contains(lastChar)) {
      _updateResultWithError("Syntax Error");
      return false;
    }
    return true;
  }
}
