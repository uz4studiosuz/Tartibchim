/// O'zbekcha (lotin) sana, vaqt va pul formatlari.
class F {
  static const months = [
    'yanvar',
    'fevral',
    'mart',
    'aprel',
    'may',
    'iyun',
    'iyul',
    'avgust',
    'sentabr',
    'oktabr',
    'noyabr',
    'dekabr',
  ];
  static const monthsTitle = [
    'Yanvar',
    'Fevral',
    'Mart',
    'Aprel',
    'May',
    'Iyun',
    'Iyul',
    'Avgust',
    'Sentabr',
    'Oktabr',
    'Noyabr',
    'Dekabr',
  ];
  static const weekdays = [
    'Dushanba',
    'Seshanba',
    'Chorshanba',
    'Payshanba',
    'Juma',
    'Shanba',
    'Yakshanba',
  ];
  static const weekdaysShort = ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'];

  /// 2026-12-09 ko'rinishidagi kalit.
  static String key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_pad2(d.month)}-${_pad2(d.day)}';

  static DateTime parseKey(String k) {
    final p = k.split('-').map(int.parse).toList();
    return DateTime(p[0], p[1], p[2]);
  }

  static DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// "Seshanba, 9-dekabr"
  static String longDate(DateTime d) =>
      '${weekdays[d.weekday - 1]}, ${d.day}-${months[d.month - 1]}';

  /// "9-dekabr"
  static String shortDate(DateTime d) => '${d.day}-${months[d.month - 1]}';

  static String time(DateTime d) => '${_pad2(d.hour)}:${_pad2(d.minute)}';

  static String monthYear(DateTime d) =>
      '${monthsTitle[d.month - 1]} ${d.year}';

  /// "Bugun", "Kecha" yoki "7-dekabr, Dushanba"
  static String relativeDay(DateTime d) {
    final today = dayOnly(DateTime.now());
    final diff = today.difference(dayOnly(d)).inDays;
    if (diff == 0) return 'Bugun';
    if (diff == 1) return 'Kecha';
    return '${shortDate(d)}, ${weekdays[d.weekday - 1]}';
  }

  /// 1250000 -> "1 250 000"
  static String money(int v) {
    final neg = v < 0;
    final s = v.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return '${neg ? '−' : ''}$b';
  }

  /// "1 soat 20 daqiqa", "35 daqiqa"
  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0 && m > 0) return '$h soat $m daqiqa';
    if (h > 0) return '$h soat';
    if (m > 0) return '$m daqiqa';
    return '1 daqiqa';
  }

  static String _pad2(int v) => v.toString().padLeft(2, '0');
}
