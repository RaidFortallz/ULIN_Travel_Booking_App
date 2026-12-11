import 'package:intl/intl.dart';

String formatRupiah(int? value) {
  if (value == null || value == 0) return 'Free';

  return NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  ).format(value);
}

String formatCompact(int value) {
  return NumberFormat.compact(locale: 'en').format(value);
}

String capitalize(String value) {
  if (value.isEmpty) return value;
  return value[0].toUpperCase() + value.substring(1);
}