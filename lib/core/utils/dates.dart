import 'package:intl/intl.dart';

const String _locale = 'en_US';

String apiDate(DateTime date) => DateFormat('yyyy-MM-dd', _locale).format(date);

DateTime parseApiDate(String value) {
  final parts = value.split('-');

  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String formatVisitDate(DateTime date) =>
    DateFormat('EEE, d MMM yyyy', _locale).format(date);

String formatMonthYear(DateTime date) =>
    DateFormat('MMMM yyyy', _locale).format(date);

String formatTimeLeft(Duration duration) {
  final total = duration.inSeconds.clamp(0, 359999);
  final minutes = total ~/ 60;
  final seconds = total % 60;

  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}
