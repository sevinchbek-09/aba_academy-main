import 'package:intl/intl.dart';

class AppFormatters {
  static String formatMoney(num amount) {
    final formatter = NumberFormat('#,###', 'fr_FR');
    final formatted =
        formatter.format(amount).replaceAll(RegExp(r'[\s\u202f\u00a0]+'), ' ');
    return '$formatted so‘m';
  }

  static String formatDate(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd.MM.yyyy').format(date);
  }

  static String formatTime(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('HH:mm').format(date);
  }

  static String formatDateTime(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd.MM.yyyy HH:mm').format(date);
  }
}
