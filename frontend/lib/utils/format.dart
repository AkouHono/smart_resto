import 'package:intl/intl.dart';

final NumberFormat _fcfa = NumberFormat.decimalPattern('fr_FR');

/// 6000 -> "6 000 FCFA"
String formatPrice(num amount) => '${_fcfa.format(amount.round())} FCFA';

/// The API sends amounts as strings ("8.50") to keep decimal precision.
double parseAmount(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0;
}
