import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _rupiah =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _thousandFmt = NumberFormat.decimalPattern('id_ID');

String rupiah(num value) => _rupiah.format(value.round());

String formatThousands(num value) =>
    value.round() <= 0 ? '' : _thousandFmt.format(value.round());

String fmtDate(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);

String fmtShortDate(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);

String fmtDay(DateTime d) => DateFormat('EEEE, d MMM', 'id_ID').format(d);

String fmtRange(DateTime a, DateTime b) {
  final start = dateOnly(a);
  final end = dateOnly(b);
  if (start.year == end.year && start.month == end.month) {
    if (start.day == end.day) return fmtDate(start);
    return '${start.day}–${fmtDate(end)}';
  }
  if (start.year == end.year) {
    return '${DateFormat('d MMM', 'id_ID').format(start)}–${fmtDate(end)}';
  }
  return '${fmtDate(start)}–${fmtDate(end)}';
}

String fmtTime24(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Mengurai input uang Rupiah ke bilangan bulat non-negatif secara aman:
/// - Menolak tanda minus ("-50000" -> 0)
/// - Membuang desimal sen pada paste ("5000000.00" atau "5.000.000,50" -> 5000000)
/// - Mengabaikan titik pemisah ribuan ("5.000.000" -> 5000000)
int parseRupiahInt(String raw) {
  var s = raw.trim();
  if (s.isEmpty || s.startsWith('-')) return 0;

  // Buang simbol mata uang & spasi
  s = s.replaceAll(RegExp(r'[Rp\s]'), '');
  if (s.startsWith('-')) return 0;

  // Tangani desimal di akhir seperti ",00" atau ".00" (1-2 digit desimal, bukan 3 digit ribuan)
  s = s.replaceFirst(RegExp(r'[.,]\d{1,2}$'), '');

  final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return 0;
  return int.tryParse(digits) ?? 0;
}

double parseAmount(String s) => parseRupiahInt(s).toDouble();

/// Formatter input angka Rupiah otomatis dengan titik pemisah ribuan (cth. 5.000.000).
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.trim().isEmpty) {
      return const TextEditingValue();
    }
    final value = parseRupiahInt(newValue.text);
    if (value <= 0) {
      return const TextEditingValue();
    }
    final formatted = _thousandFmt.format(value);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
