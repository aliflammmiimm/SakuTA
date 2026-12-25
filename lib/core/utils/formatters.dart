import 'package:flutter/services.dart';

const List<String> shortIndoMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> fullIndoMonths = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Urutan hari dimulai dari Senin (`DateTime.monday == 1`).
const List<String> shortIndoWeekdays = <String>[
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

/// Memformat tanggal singkat bergaya Indonesia, misalnya `1 Des` atau `31 Des`.
String formatShortIndoDate(DateTime date) {
  return '${date.day} ${shortIndoMonths[date.month - 1]}';
}

/// Memformat bulan dan tahun penuh berbahasa Indonesia, misalnya `Desember 2026`.
String formatFullIndoMonthYear(DateTime date) {
  return '${fullIndoMonths[date.month - 1]} ${date.year}';
}

/// Memformat hari, tanggal, bulan singkat, dan tahun, misalnya `Sel, 1 Des 2026`.
String formatIndoDayDateYear(DateTime date) {
  final weekday = shortIndoWeekdays[date.weekday - 1];
  return '$weekday, ${date.day} ${shortIndoMonths[date.month - 1]} ${date.year}';
}

/// Memformat angka integer ke format ribuan bertitik, misalnya `1500000` -> `1.500.000`.
String formatThousands(int value) {
  final raw = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final reversedIndex = raw.length - i;
    buffer.write(raw[i]);
    if (reversedIndex > 1 && reversedIndex % 3 == 1) {
      buffer.write('.');
    }
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}

/// Mengambil nilai integer Rupiah dari teks input seperti `Rp 1.500.000`.
int? parseRupiah(String input) {
  final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

/// Formatter input Rupiah otomatis saat pengguna mengetik angka.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }

    // Batasi maksimal 12 digit agar tetap aman pada nilai int & tampilan pill.
    final trimmed = digits.length > 12 ? digits.substring(0, 12) : digits;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return oldValue;

    final formatted = 'Rp ${formatThousands(parsed)}';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
