import 'package:intl/intl.dart';

extension StringX on String {
  String get capitalize =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  bool get isValidZimPhone {
    final cleaned = replaceAll(RegExp(r'[\s\-()]'), '');
    return RegExp(r'^\+263\d{7,12}$').hasMatch(cleaned);
  }
}

extension DoubleX on double {
  String toCurrency(String currency) {
    final symbol = currency == 'ZWG' ? 'ZWG ' : r'$';
    return '$symbol${NumberFormat('#,##0.00').format(this)}';
  }
}

extension DateTimeX on DateTime {
  String get formatted => DateFormat('dd MMM yyyy, HH:mm').format(this);
}
