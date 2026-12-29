import 'package:intl/intl.dart';

import '../../features/account/models/currency.dart';

extension DateTimeFormatting on DateTime {
  String toShortDate() {
    return DateFormat('dd.MM.yyyy').format(this);
  }

  /// 'Сьогодні', 'Вчора' or '05.03.2026'.
  String toRelativeDay({DateTime? now}) {
    final today = now ?? DateTime.now();
    final days = DateTime.utc(today.year, today.month, today.day).difference(DateTime.utc(year, month, day)).inDays;
    if (days == 0) return 'Сьогодні';
    if (days == 1) return 'Вчора';
    return toShortDate();
  }

  String toTime() {
    return DateFormat('HH:mm').format(this);
  }
}

extension CurrencySymbol on Currency {
  String get symbol => switch (this) {
    Currency.uah => '₴',
    Currency.usd => r'$',
    Currency.eur => '€',
  };
}

extension MoneyFormat on int {
  String toMoney(Currency currency) {
    final text = NumberFormat.currency(locale: 'uk', symbol: currency.symbol, decimalDigits: 2).format(this / 100);
    // The locale uses a hyphen, which is easy to miss before a large balance.
    return text.replaceFirst('-', '−');
  }
}