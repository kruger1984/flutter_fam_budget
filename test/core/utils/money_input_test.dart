import 'package:family_budget/core/utils/money_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseAmount() розпізнає набрані та скопійовані суми', () {
    const amounts = {
      '100': 10000,
      '1250,5': 125050,
      '1250.50': 125050,
      ',50': 50,
      '0': 0,
      '1 250,50': 125050,
      '1\u00A0250,50 ₴': 125050,
      '₴250': 25000,
      '250 грн.': 25000,
      '1,250.50': 125050,
      '1.250,50': 125050,
      '1,250,000': 125000000,
      '0,29': 29,
      '1234567,89': 123456789,
    };

    for (final MapEntry(key: text, value: amount) in amounts.entries) {
      expect(parseAmount(text), amount, reason: text);
    }
  });

  test('parseAmount() не вгадує неоднозначну суму', () {
    for (final text in ['', '-5', '1,250', '1.25.3', 'обід 100', '1.250,000.5', '12345678901', ',']) {
      expect(parseAmount(text), isNull, reason: text);
    }
  });

  test('formatAmountInput() показує копійки лише тоді, коли вони є', () {
    expect(formatAmountInput(125000), '1250');
    expect(formatAmountInput(125050), '1250,50');
    expect(formatAmountInput(5), '0,05');
  });

  group('AmountInputFormatter', () {
    String edit(String before, String after) =>
        const AmountInputFormatter().formatEditUpdate(TextEditingValue(text: before), TextEditingValue(text: after)).text;

    test('не дає набрати зайве', () {
      expect(edit('12,34', '12,345'), '12,34');
      expect(edit('12', '12a'), '12');
      expect(edit('12,', '12,,'), '12,');
      expect(edit('', ','), ',');
    });

    test('вставлену суму розпізнає, а незрозумілу не обрізає', () {
      expect(edit('', '1 250,50'), '1250,50');
      expect(edit('', '₴250'), '250');
      expect(edit('', '1,250'), '1,250');
    });
  });
}
