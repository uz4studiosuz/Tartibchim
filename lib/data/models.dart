import 'package:flutter/material.dart';

String newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

/// Besh vaqt namoz.
enum Prayer {
  bomdod('Bomdod'),
  peshin('Peshin'),
  asr('Asr'),
  shom('Shom'),
  xufton('Xufton');

  const Prayer(this.label);
  final String label;
}

class Habit {
  Habit({
    required this.id,
    required this.title,
    this.target = 1,
    this.unit = '',
    this.icon = 'star',
    this.slot = HabitSlot.day,
  });

  final String id;
  HabitSlot slot;
  String title;
  int target; // 1 bo'lsa oddiy belgilash, ko'p bo'lsa sanoq
  String unit; // "sahifa", "marta"
  String icon;

  bool get isCounter => target > 1;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'target': target,
    'unit': unit,
    'icon': icon,
    'slot': slot.name,
  };
  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    id: j['id'],
    title: j['title'],
    target: j['target'] ?? 1,
    unit: j['unit'] ?? '',
    icon: j['icon'] ?? 'star',
    slot: HabitSlot.values.firstWhere(
      (e) => e.name == j['slot'],
      orElse: () => HabitSlot.day,
    ),
  );

  static const icons = <String, IconData>{
    'book': Icons.menu_book_outlined,
    'sport': Icons.local_fire_department_outlined,
    'beads': Icons.blur_circular_rounded,
    'moon': Icons.nightlight_outlined,
    'drop': Icons.water_drop_outlined,
    'walk': Icons.person_outline_rounded,
    'pen': Icons.edit_outlined,
    'heart': Icons.favorite_border_rounded,
    'sun': Icons.wb_sunny_outlined,
    'star': Icons.star_outline_rounded,
    'brush': Icons.brush_rounded,
    'shower': Icons.shower_outlined,
    'bed': Icons.bed_outlined,
    'glass': Icons.local_drink_outlined,
    'hands': Icons.clean_hands_outlined,
    'phoneoff': Icons.phonelink_off_rounded,
    'alarm': Icons.alarm_rounded,
    'shirt': Icons.checkroom_rounded,
    'food': Icons.restaurant_rounded,
    'family': Icons.people_outline_rounded,
    'home': Icons.home_outlined,
  };

  IconData get iconData => icons[icon] ?? Icons.star_outline_rounded;
}

/// Odat qaysi vaqtga tegishli: ertalabki tartib, kun davomida, kechki tartib.
enum HabitSlot {
  morning('Ertalab'),
  day('Kun davomida'),
  evening('Kechqurun');

  const HabitSlot(this.label);
  final String label;
}

class Task {
  Task({required this.id, required this.title, this.done = false});
  final String id;
  String title;
  bool done;
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done};
  factory Task.fromJson(Map<String, dynamic> j) =>
      Task(id: j['id'], title: j['title'], done: j['done'] ?? false);
}

class Reflection {
  Reflection({
    this.good = '',
    this.thanks = '',
    this.improve = '',
    this.mood = 0,
  });
  String good;
  String thanks;
  String improve;
  int mood; // 1..5, 0 = belgilanmagan

  bool get isEmpty =>
      good.trim().isEmpty &&
      thanks.trim().isEmpty &&
      improve.trim().isEmpty &&
      mood == 0;

  Map<String, dynamic> toJson() => {
    'good': good,
    'thanks': thanks,
    'improve': improve,
    'mood': mood,
  };
  factory Reflection.fromJson(Map<String, dynamic> j) => Reflection(
    good: j['good'] ?? '',
    thanks: j['thanks'] ?? '',
    improve: j['improve'] ?? '',
    mood: j['mood'] ?? 0,
  );

  static const moods = ['Og\'ir', 'Past', 'O\'rtacha', 'Yaxshi', 'A\'lo'];
}

/// Bir kunlik yozuv.
class DayLog {
  DayLog();
  final Set<Prayer> prayers = {};
  final Map<String, int> habits = {}; // habitId -> bajarilgan son
  final List<Task> tasks = [];
  Reflection? reflection;

  /// Qo'shimcha kunlik qiymatlar (kalitlar [Extra] da):
  /// uyqu vaqtlari, ro'za, juma amallari, ijtimoiy tarmoq daqiqalari.
  final Map<String, int> extras = {};

  bool flag(String k) => (extras[k] ?? 0) > 0;

  Map<String, dynamic> toJson() => {
    'p': prayers.map((e) => e.name).toList(),
    'h': habits,
    't': tasks.map((e) => e.toJson()).toList(),
    if (reflection != null) 'r': reflection!.toJson(),
    if (extras.isNotEmpty) 'x': extras,
  };

  factory DayLog.fromJson(Map<String, dynamic> j) {
    final d = DayLog();
    for (final n in (j['p'] as List? ?? [])) {
      final p = Prayer.values.where((e) => e.name == n);
      if (p.isNotEmpty) d.prayers.add(p.first);
    }
    (j['h'] as Map? ?? {}).forEach(
      (k, v) => d.habits[k as String] = (v as num).toInt(),
    );
    for (final t in (j['t'] as List? ?? [])) {
      d.tasks.add(Task.fromJson(Map<String, dynamic>.from(t)));
    }
    if (j['r'] != null) {
      d.reflection = Reflection.fromJson(Map<String, dynamic>.from(j['r']));
    }
    (j['x'] as Map? ?? {}).forEach(
      (k, v) => d.extras[k as String] = (v as num).toInt(),
    );
    return d;
  }
}

/// [DayLog.extras] kalitlari.
class Extra {
  static const bed = 'bed'; // yotgan vaqt, yarim tundan daqiqalar
  static const wake = 'wake'; // turgan vaqt
  static const fast = 'fast'; // ro'za tutildi
  static const social = 'social'; // ijtimoiy tarmoqda daqiqa
  static const jumaGusl = 'j_gusl';
  static const jumaKahf = 'j_kahf';
  static const jumaSalovot = 'j_salovot';
  static const jumaEarly = 'j_early';

  static const juma = [
    (jumaGusl, 'G\'usl qilish', Icons.shower_outlined),
    (jumaKahf, 'Kahf surasini o\'qish', Icons.menu_book_outlined),
    (jumaSalovot, 'Ko\'p salovot aytish', Icons.blur_circular_rounded),
    (jumaEarly, 'Juma namoziga erta borish', Icons.mosque_outlined),
  ];

  /// Uyqu davomiyligi (daqiqa) yoki null.
  static int? sleepMinutes(DayLog? l) {
    final b = l?.extras[bed];
    final w = l?.extras[wake];
    if (b == null || w == null) return null;
    return (w - b + 1440) % 1440;
  }
}

/// Jamg'arma yoki qarz maqsadi.
class Goal {
  Goal({
    required this.id,
    required this.title,
    required this.target,
    this.saved = 0,
    this.debt = false,
  });
  final String id;
  String title;
  int target;
  int saved; // jamg'arilgan yoki qaytarilgan summa
  bool debt;

  double get progress => target <= 0 ? 0 : (saved / target).clamp(0, 1).toDouble();

  Map<String, dynamic> toJson() => {'id': id, 't': title, 'g': target, 's': saved, 'd': debt};
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
    id: j['id'],
    title: j['t'] ?? '',
    target: (j['g'] as num?)?.toInt() ?? 0,
    saved: (j['s'] as num?)?.toInt() ?? 0,
    debt: j['d'] ?? false,
  );
}

/// Pul kategoriyalari.
class Category {
  const Category(this.id, this.label, this.icon, {this.income = false});
  final String id;
  final String label;
  final IconData icon;
  final bool income;

  static const all = [
    Category('food', 'Oziq-ovqat', Icons.shopping_cart_outlined),
    Category('transport', 'Yo\'l', Icons.directions_bus_outlined),
    Category('home', 'Uy-ro\'zg\'or', Icons.home_outlined),
    Category('bills', 'Kommunal, aloqa', Icons.bolt_rounded),
    Category('clothes', 'Kiyim', Icons.checkroom_rounded),
    Category('health', 'Sog\'liq', Icons.favorite_border_rounded),
    Category('family', 'Oila', Icons.people_outline_rounded),
    Category('sadaqa', 'Sadaqa', Icons.volunteer_activism_outlined),
    Category('debt', 'Qarz', Icons.swap_horiz_rounded),
    Category('other', 'Boshqa', Icons.more_horiz_rounded),
    Category('salary', 'Maosh', Icons.work_outline_rounded, income: true),
    Category(
      'side',
      'Qo\'shimcha daromad',
      Icons.add_circle_outline_rounded,
      income: true,
    ),
    Category('gift', 'Sovg\'a', Icons.card_giftcard_rounded, income: true),
    Category('other_in', 'Boshqa', Icons.more_horiz_rounded, income: true),
  ];

  static List<Category> get expense => all.where((e) => !e.income).toList();
  static List<Category> get incomes => all.where((e) => e.income).toList();

  static Category byId(String id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all[9]);
}

class Txn {
  Txn({
    required this.id,
    required this.amount,
    required this.income,
    required this.category,
    required this.date,
    this.note = '',
  });
  final String id;
  int amount;
  bool income;
  String category;
  DateTime date;
  String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'a': amount,
    'i': income,
    'c': category,
    'd': date.millisecondsSinceEpoch,
    'n': note,
  };
  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
    id: j['id'],
    amount: (j['a'] as num).toInt(),
    income: j['i'] ?? false,
    category: j['c'] ?? 'other',
    date: DateTime.fromMillisecondsSinceEpoch(j['d']),
    note: j['n'] ?? '',
  );
}

/// Nafs bilan kurash yozuvi: xohish qachon, qayerda, nima sababdan keldi.
class UrgeLog {
  UrgeLog({
    required this.time,
    required this.resisted,
    this.place = '',
    this.feeling = '',
    this.note = '',
  });
  final DateTime time;
  final bool resisted;
  final String place;
  final String feeling;
  final String note;

  static const places = [
    'Uyda, yolg\'iz',
    'Yotoqda',
    'Ishda',
    'Ko\'chada',
    'Boshqa',
  ];
  static const feelings = [
    'Zerikish',
    'Stress',
    'Charchoq',
    'Yolg\'izlik',
    'Xafalik',
    'Telefonda vaqt o\'tkazish',
  ];

  Map<String, dynamic> toJson() => {
    't': time.millisecondsSinceEpoch,
    'r': resisted,
    'p': place,
    'f': feeling,
    'n': note,
  };
  factory UrgeLog.fromJson(Map<String, dynamic> j) => UrgeLog(
    time: DateTime.fromMillisecondsSinceEpoch(j['t']),
    resisted: j['r'] ?? true,
    place: j['p'] ?? '',
    feeling: j['f'] ?? '',
    note: j['n'] ?? '',
  );
}


/// Foydalanuvchi kun rejasiga o'zi qo'shgan qadam.
class CustomStep {
  CustomStep({required this.id, required this.title, required this.minute, this.how = ''});
  final String id;
  String title;
  int minute; // yarim tundan daqiqalar
  String how;

  Map<String, dynamic> toJson() => {'id': id, 't': title, 'm': minute, 'h': how};
  factory CustomStep.fromJson(Map<String, dynamic> j) => CustomStep(
    id: j['id'],
    title: j['t'] ?? '',
    minute: (j['m'] as num?)?.toInt() ?? 12 * 60,
    how: j['h'] ?? '',
  );
}
