import 'package:flutter/services.dart';

final _spaces = RegExp(r"[\s\u00A0\u202F'’]");
final _currency = RegExp(r'^(₴|\$|€|uah|usd|eur|грн\.?)|(₴|\$|€|uah|usd|eur|грн\.?)$', caseSensitive: false);

/// Kopecks from a typed or pasted amount such as '1 250,50', '1,250.50' or '₴250'.
///
/// Returns null when the text is not an amount or can be read in two ways ('1,250').
int? parseAmount(String text) {
  final value = text.replaceAll(_spaces, '').replaceAll(_currency, '');
  if (!RegExp(r'^[\d.,]*\d[\d.,]*$').hasMatch(value)) return null;

  final separators = RegExp(r'[.,]').allMatches(value).toList();
  if (separators.isEmpty) return _toMinor(value, '');

  final last = separators.last;
  final whole = value.substring(0, last.start);
  final fraction = value.substring(last.end);

  if (separators.length == 1) return fraction.length > 2 ? null : _toMinor(whole, fraction);

  final isDecimal = !whole.contains(last[0]!);
  final grouped = isDecimal ? whole : value;
  // Both kinds of separators inside the groups, as in '1.250,000.5', are not an amount.
  if (!RegExp(r'^\d{1,3}(\.\d{3})+$|^\d{1,3}(,\d{3})+$').hasMatch(grouped)) return null;
  if (isDecimal && fraction.length > 2) return null;
  return _toMinor(grouped.replaceAll(RegExp(r'[.,]'), ''), isDecimal ? fraction : '');
}

/// Without floating point, so that no kopeck is lost.
int? _toMinor(String whole, String fraction) {
  if (whole.length > AmountInputFormatter.maxWholeDigits) return null;
  return int.parse('${whole.isEmpty ? '0' : whole}${fraction.padRight(2, '0')}');
}

/// The text of an amount field: '1250' or '1250,50'.
String formatAmountInput(int amount) {
  final whole = amount ~/ 100;
  final fraction = amount % 100;
  return fraction == 0 ? '$whole' : '$whole,${fraction.toString().padLeft(2, '0')}';
}

/// Keeps typing within an amount. A pasted text is recognized or left as it is, so that nothing is cut off silently.
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();

  static const maxWholeDigits = 10;
  static final _typed = RegExp('^\\d{0,$maxWholeDigits}([.,]\\d{0,2})?\$');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final isDeletion = newValue.text.length < oldValue.text.length;
    if (isDeletion || _typed.hasMatch(newValue.text)) return newValue;

    final amount = parseAmount(newValue.text);
    if (amount != null) {
      final text = formatAmountInput(amount);
      return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
    }

    final isTyped = newValue.text.length - oldValue.text.length <= 1;
    return isTyped && oldValue.text.isNotEmpty ? oldValue : newValue;
  }
}
