import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/currency.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Роздільник тисяч і відступ перед валютою — нерозривні пробіли.
  String plain(String text) => text.replaceAll(RegExp(r'[\u00A0\u202F]'), ' ');

  test('toMoney() форматує суму українською', () {
    expect(plain(237000.toMoney(Currency.usd)), r'2 370,00 $');
    expect(plain(20200.toMoney(Currency.uah)), '202,00 ₴');
    expect(plain(123456789.toMoney(Currency.eur)), '1 234 567,89 €');
    expect(plain((-150).toMoney(Currency.uah)), '-1,50 ₴');
  });

  test('toRelativeDay() називає сьогодні та вчора словами', () {
    final now = DateTime(2026, 3, 1, 0, 5);

    expect(DateTime(2026, 3, 1, 0, 1).toRelativeDay(now: now), 'Сьогодні');
    expect(DateTime(2026, 2, 28, 23, 59).toRelativeDay(now: now), 'Вчора');
    expect(DateTime(2026, 2, 27, 10).toRelativeDay(now: now), '27.02.2026');
  });
}
