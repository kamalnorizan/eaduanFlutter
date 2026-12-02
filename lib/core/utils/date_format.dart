/// Format tarikh ringkas dalam Bahasa Melayu (tanpa pakej intl).
abstract final class DateFormatMs {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mac',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Ogo',
    'Sep',
    'Okt',
    'Nov',
    'Dis',
  ];

  /// "28 Nov" (tahun semasa) atau "28 Nov 2025".
  static String short(DateTime date, {DateTime? now}) {
    final d = date.toLocal();
    final current = (now ?? DateTime.now()).toLocal();
    final base = '${d.day} ${_months[d.month - 1]}';
    return d.year == current.year ? base : '$base ${d.year}';
  }

  /// "28 Nov 2026".
  static String date(DateTime date) {
    final d = date.toLocal();
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  /// "28 Nov 2026, 15:45".
  static String dateTime(DateTime date) {
    final d = date.toLocal();
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '${DateFormatMs.date(d)}, $hh:$mm';
  }
}
