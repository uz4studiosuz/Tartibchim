import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/format.dart';
import 'cities.dart';
import 'models.dart';
import 'workouts.dart';
import '../services/prayer.dart';

class Settings {
  String name = '';
  String cityId = 'tashkent';
  ThemeMode theme = ThemeMode.system;
  bool onboarded = false;
  bool notifyPrayers = true;
  bool notifyMorning = true;
  bool notifyEvening = true;
  bool notifyNight = true;
  bool balanceAsked = false;
  bool notifyWeekly = true;
  bool notifyJuma = true;
  bool notifyFast = true;
  bool notifyPlan = true;
  int socialLimit = 60; // ijtimoiy tarmoqlar uchun kunlik limit, daqiqa
  int qazaDebt = 0; // o'qilishi kerak bo'lgan qazo namozlar soni
  bool alarmOn = false; // ertalabki budilnik
  int alarmReps = 10; // o'chirish uchun o'tirib-turish soni
  String alarmMode = 'camera'; // camera (asosiy) | sensor
  int alarmSeen = 0; // oxirgi qayd qilingan budilnik o'chirilishi (ms)

  // ---- Shaxsiy kun tartibi (daqiqalar yarim tundan) ----
  bool routineSet = false; // foydalanuvchi tartibni tasdiqladimi
  int wakeMin = 6 * 60; // ish kuni turish
  int restWakeMin = 7 * 60; // dam olish kuni turish
  int leaveMin = 7 * 60 + 45; // ishga chiqish
  int homeMin = 17 * 60; // uyga qaytish
  int bedGoal = 23 * 60; // maqsad: yotish
  int bedStart = 23 * 60 + 30; // boshlang'ich yotish (asta-sekin)
  bool bedGradual = true;
  List<int> workDays = [1, 2, 3, 4, 5, 6];
  bool prayerLadder = true; // namozni bosqichma-bosqich
  Map<String, int> prayerAdj = {}; // namoz nomi -> +/- daqiqa
  bool guslThursday = false; // juma g'uslini payshanba kechqurun
  int routineSince = DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
    'rset': routineSet,
    'rw': wakeMin,
    'rrw': restWakeMin,
    'rl': leaveMin,
    'rh': homeMin,
    'bg': bedGoal,
    'bs': bedStart,
    'bgr': bedGradual,
    'wd': workDays,
    'pl': prayerLadder,
    'pa': prayerAdj,
    'gt': guslThursday,
    'rs': routineSince,
    'npl': notifyPlan,
    'nw': notifyWeekly,
    'nj': notifyJuma,
    'nf': notifyFast,
    'sl': socialLimit,
    'qd': qazaDebt,
    'al': alarmOn,
    'ar': alarmReps,
    'am': alarmMode,
    'as': alarmSeen,
    'name': name,
    'city': cityId,
    'theme': theme.name,
    'onb': onboarded,
    'np': notifyPrayers,
    'nm': notifyMorning,
    'ne': notifyEvening,
    'nn': notifyNight,
    'ba': balanceAsked,
  };

  void load(Map<String, dynamic> j) {
    name = j['name'] ?? '';
    cityId = j['city'] ?? 'tashkent';
    theme = ThemeMode.values.firstWhere(
      (e) => e.name == j['theme'],
      orElse: () => ThemeMode.system,
    );
    onboarded = j['onb'] ?? false;
    notifyPrayers = j['np'] ?? true;
    notifyMorning = j['nm'] ?? true;
    notifyEvening = j['ne'] ?? true;
    notifyNight = j['nn'] ?? true;
    balanceAsked = j['ba'] ?? false;
    notifyPlan = j['npl'] ?? true;
    notifyWeekly = j['nw'] ?? true;
    notifyJuma = j['nj'] ?? true;
    notifyFast = j['nf'] ?? true;
    socialLimit = (j['sl'] as num?)?.toInt() ?? 60;
    qazaDebt = (j['qd'] as num?)?.toInt() ?? 0;
    alarmOn = j['al'] ?? false;
    alarmReps = (j['ar'] as num?)?.toInt() ?? 10;
    alarmMode = (j['am'] ?? 'camera') == 'sensor' ? 'sensor' : 'camera';
    alarmSeen = (j['as'] as num?)?.toInt() ?? 0;
    int n(String k, int d) => (j[k] as num?)?.toInt() ?? d;
    routineSet = j['rset'] ?? false;
    wakeMin = n('rw', 6 * 60);
    restWakeMin = n('rrw', 7 * 60);
    leaveMin = n('rl', 7 * 60 + 45);
    homeMin = n('rh', 17 * 60);
    bedGoal = n('bg', 23 * 60);
    bedStart = n('bs', 23 * 60 + 30);
    bedGradual = j['bgr'] ?? true;
    workDays = (j['wd'] as List? ?? [1, 2, 3, 4, 5, 6]).map((e) => (e as num).toInt()).toList();
    prayerLadder = j['pl'] ?? true;
    prayerAdj = (j['pa'] as Map? ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    guslThursday = j['gt'] ?? false;
    routineSince = n('rs', DateTime.now().millisecondsSinceEpoch);
  }
}

/// Ilovaning yagona holati. Hammasi telefon xotirasida (SharedPreferences) saqlanadi.
class AppStore extends ChangeNotifier {
  static const _key = 'tartibchim.v1';

  final settings = Settings();
  final List<Habit> habits = [];
  final Map<String, DayLog> days = {};
  final List<Txn> txns = [];
  final Map<String, int> limits = {}; // kategoriya -> oylik limit
  final List<UrgeLog> urges = [];
  final List<WorkoutLog> workouts = [];
  final Set<String> planHidden = {}; // kun rejasidan yashirilgan qadamlar
  final Map<String, int> planTimes = {}; // qadam -> o'zgartirilgan vaqt (daqiqa)
  final List<CustomStep> customSteps = [];
  final List<Goal> goals = [];
  final Map<String, String> weekGoals = {}; // dushanba kaliti -> hafta maqsadi
  int openingBalance = 0;
  int seedVersion = 0;
  DateTime? cleanSince;
  int bestClean = 0;

  SharedPreferences? _prefs;
  Timer? _saveTimer;

  /// Sozlamalar o'zgarganda eslatmalarni qayta rejalash uchun.
  VoidCallback? onScheduleChanged;

  City get city => City.byId(settings.cityId);

  // ---------- Yuklash / saqlash ----------

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw == null) {
      _seed();
      return;
    }
    try {
      _apply(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Buzilgan ma'lumot: ilova ishlashda davom etsin.
      _seed();
    }
  }

  void _apply(Map<String, dynamic> j) {
    {
      settings.load(Map<String, dynamic>.from(j['settings'] ?? {}));
      habits
        ..clear()
        ..addAll(
          (j['habits'] as List? ?? []).map(
            (e) => Habit.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
      days.clear();
      (j['days'] as Map? ?? {}).forEach(
        (k, v) =>
            days[k as String] = DayLog.fromJson(Map<String, dynamic>.from(v)),
      );
      txns
        ..clear()
        ..addAll(
          (j['txns'] as List? ?? []).map(
            (e) => Txn.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
      limits.clear();
      (j['limits'] as Map? ?? {}).forEach(
        (k, v) => limits[k as String] = (v as num).toInt(),
      );
      urges
        ..clear()
        ..addAll(
          (j['urges'] as List? ?? []).map(
            (e) => UrgeLog.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
      workouts
        ..clear()
        ..addAll(
          (j['workouts'] as List? ?? []).map(
            (e) => WorkoutLog.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
      goals
        ..clear()
        ..addAll(
          (j['goals'] as List? ?? []).map(
            (e) => Goal.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
      planHidden
        ..clear()
        ..addAll((j['planHidden'] as List? ?? []).cast<String>());
      planTimes.clear();
      (j['planTimes'] as Map? ?? {}).forEach(
        (k, v) => planTimes[k as String] = (v as num).toInt(),
      );
      customSteps
        ..clear()
        ..addAll(
          (j['custom'] as List? ?? []).map(
            (e) => CustomStep.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
      weekGoals
        ..clear()
        ..addAll(Map<String, String>.from(j['weekGoals'] as Map? ?? {}));
      openingBalance = (j['open'] as num?)?.toInt() ?? 0;
      seedVersion = (j['seed'] as num?)?.toInt() ?? 1;
      _migrate();
      _syncPrayerAdjust();
      cleanSince = j['clean'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(j['clean']);
      bestClean = j['best'] ?? 0;
    }
  }

  // ---------- Zaxira ----------

  /// Barcha ma'lumotlarni JSON matn sifatida (zaxira fayli uchun).
  String exportJson() => const JsonEncoder.withIndent(' ').convert({
    'app': 'tartibchim',
    'exported': DateTime.now().toIso8601String(),
    ..._toJson(),
  });

  /// Zaxira faylidan tiklash. Xato bo'lsa, mavjud ma'lumotga tegmaydi.
  Future<void> importJson(String text) async {
    final j = jsonDecode(text);
    if (j is! Map<String, dynamic> || j['app'] != 'tartibchim') {
      throw const FormatException('Bu Tartibchim zaxira fayli emas');
    }
    final backup = jsonEncode(_toJson());
    try {
      _apply(j);
    } catch (_) {
      _apply(jsonDecode(backup) as Map<String, dynamic>);
      rethrow;
    }
    _changed();
    await saveNow();
    onScheduleChanged?.call();
  }

  void _seed() {
    habits
      ..clear()
      ..addAll([
        ..._routineHabits(),
        _familyHabit(),
        _houseHabit(),
        Habit(
          id: 'quran',
          title: "Qur'on o'qish",
          unit: 'sahifa',
          icon: 'book',
        ),
        Habit(
          id: 'zikr',
          title: "Zikr, istig'for",
          target: 100,
          unit: 'marta',
          icon: 'beads',
        ),
        Habit(id: 'sport', title: "Sport", icon: 'sport'),
        Habit(id: 'read', title: "Kitob o'qish, 10 daqiqa", icon: 'pen'),
      ]);
    seedVersion = _seedLatest;
    cleanSince = DateTime.now();
  }

  static const _seedLatest = 4;

  static Habit _houseHabit() => Habit(
    id: 'house',
    title: "Uyga yordam: bitta ish",
    icon: 'home',
    slot: HabitSlot.evening,
  );

  static Habit _familyHabit() => Habit(
    id: 'family',
    title: 'Oila bilan telefonsiz 20 daqiqa',
    icon: 'family',
    slot: HabitSlot.evening,
  );

  /// Ertalabki va kechki tartib: gigiyena va uyqu odatlari.
  static List<Habit> _routineHabits() => [
    Habit(
      id: 'm_bed',
      title: "To'shakni yig'ishtirish",
      icon: 'bed',
      slot: HabitSlot.morning,
    ),
    Habit(
      id: 'm_teeth',
      title: "Tish yuvish",
      icon: 'brush',
      slot: HabitSlot.morning,
    ),
    Habit(
      id: 'm_wash',
      title: "Yuz yuvish, tahorat",
      icon: 'drop',
      slot: HabitSlot.morning,
    ),
    Habit(
      id: 'm_water',
      title: "2 stakan suv ichish",
      icon: 'glass',
      slot: HabitSlot.morning,
    ),
    Habit(
      id: 'e_shower',
      title: "Dush, yuvinish",
      icon: 'shower',
      slot: HabitSlot.evening,
    ),
    Habit(
      id: 'e_teeth',
      title: "Tish yuvish",
      icon: 'brush',
      slot: HabitSlot.evening,
    ),
    Habit(
      id: 'e_clothes',
      title: "Ertangi kiyimni tayyorlash",
      icon: 'shirt',
      slot: HabitSlot.evening,
    ),
    Habit(
      id: 'e_phone',
      title: "Telefon yotoqxonadan tashqarida",
      icon: 'phoneoff',
      slot: HabitSlot.evening,
    ),
  ];

  /// Eski foydalanuvchilarga yangi standart odatlarni qo'shish.
  void _migrate() {
    if (seedVersion < 2) {
      final have = habits.map((h) => h.id).toSet();
      habits.insertAll(0, _routineHabits().where((h) => !have.contains(h.id)));
    }
    if (seedVersion < 3 && !habits.any((h) => h.id == 'family')) {
      habits.add(_familyHabit());
    }
    if (seedVersion < 4 && !habits.any((h) => h.id == 'house')) {
      habits.add(_houseHabit());
    }
    seedVersion = _seedLatest;
  }

  List<Habit> habitsIn(HabitSlot slot) =>
      habits.where((h) => h.slot == slot).toList();

  Map<String, dynamic> _toJson() => {
    'v': 1,
    'settings': settings.toJson(),
    'habits': habits.map((e) => e.toJson()).toList(),
    'days': days.map((k, v) => MapEntry(k, v.toJson())),
    'txns': txns.map((e) => e.toJson()).toList(),
    'limits': limits,
    'urges': urges.map((e) => e.toJson()).toList(),
    'clean': cleanSince?.millisecondsSinceEpoch,
    'best': bestClean,
    'workouts': workouts.map((e) => e.toJson()).toList(),
    'open': openingBalance,
    'seed': seedVersion,
    'goals': goals.map((e) => e.toJson()).toList(),
    'weekGoals': weekGoals,
    'planHidden': planHidden.toList(),
    'planTimes': planTimes,
    'custom': customSteps.map((e) => e.toJson()).toList(),
  };

  void _changed() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), saveNow);
  }

  Future<void> saveNow() async {
    _saveTimer?.cancel();
    await _prefs?.setString(_key, jsonEncode(_toJson()));
  }

  Future<void> resetAll() async {
    await _prefs?.remove(_key);
    final keepTheme = settings.theme;
    settings.load({});
    settings.theme = keepTheme;
    days.clear();
    txns.clear();
    limits.clear();
    urges.clear();
    workouts.clear();
    goals.clear();
    weekGoals.clear();
    resetPlanLocal();
    openingBalance = 0;
    bestClean = 0;
    _seed();
    _changed();
  }

  // ---------- Kun ----------

  DayLog day(DateTime d) => days.putIfAbsent(F.key(d), DayLog.new);
  DayLog? peekDay(DateTime d) => days[F.key(d)];
  DayLog get today => day(DateTime.now());

  void togglePrayer(DateTime d, Prayer p) {
    final l = day(d);
    if (l.prayers.contains(p)) {
      l.prayers.remove(p);
      l.extras.remove(qazaKey(p));
    } else {
      l.prayers.add(p);
    }
    _changed();
  }

  static String qazaKey(Prayer p) => 'qz_${p.name}';

  /// Namozni belgilash: o'z vaqtida yoki qazo qilib.
  void markPrayer(DateTime d, Prayer p, {required bool qaza}) {
    final l = day(d);
    l.prayers.add(p);
    if (qaza) {
      l.extras[qazaKey(p)] = 1;
    } else {
      l.extras.remove(qazaKey(p));
    }
    _changed();
  }

  bool isQaza(DayLog l, Prayer p) => l.prayers.contains(p) && l.flag(qazaKey(p));

  void setQazaDebt(int v) {
    settings.qazaDebt = v.clamp(0, 99999);
    _changed();
  }

  void setHabitCount(DateTime d, Habit h, int v) {
    day(d).habits[h.id] = v.clamp(0, 99999);
    _changed();
  }

  bool habitDone(DayLog? l, Habit h) => (l?.habits[h.id] ?? 0) >= h.target;

  void addTask(DateTime d, String title) {
    day(d).tasks.add(Task(id: newId(), title: title.trim()));
    _changed();
  }

  void toggleTask(DateTime d, Task t) {
    t.done = !t.done;
    _changed();
  }

  void renameTask(Task t, String title) {
    t.title = title.trim();
    _changed();
  }

  void removeTask(DateTime d, Task t) {
    day(d).tasks.removeWhere((e) => e.id == t.id);
    _changed();
  }

  void moveTaskToTomorrow(DateTime d, Task t) {
    day(d).tasks.removeWhere((e) => e.id == t.id);
    day(
      d.add(const Duration(days: 1)),
    ).tasks.add(Task(id: newId(), title: t.title));
    _changed();
  }

  void saveReflection(DateTime d, Reflection r) {
    day(d).reflection = r.isEmpty ? null : r;
    _changed();
  }

  /// Kunning umumiy bajarilishi (0..1): namozlar + odatlar + ishlar.
  double dayScore(DateTime d) {
    final l = peekDay(d);
    final total = Prayer.values.length + habits.length + (l?.tasks.length ?? 0);
    if (total == 0 || l == null) return 0;
    var done = l.prayers.length;
    for (final h in habits) {
      if (habitDone(l, h)) done++;
    }
    done += l.tasks.where((t) => t.done).length;
    return done / total;
  }

  /// Ketma-ket kunlar (bugun hali bajarilmagan bo'lsa, kechagidan hisoblanadi).
  int streakOn(bool Function(DateTime d) ok) {
    var d = F.dayOnly(DateTime.now());
    if (!ok(d)) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (ok(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  /// Eng uzoq ketma-ketlik (birinchi yozuvdan bugungacha).
  int longestOn(bool Function(DateTime d) ok) {
    if (days.isEmpty) return 0;
    final keys = days.keys.toList()..sort();
    var d = F.parseKey(keys.first);
    final end = F.dayOnly(DateTime.now());
    var best = 0, cur = 0;
    while (!d.isAfter(end)) {
      cur = ok(d) ? cur + 1 : 0;
      if (cur > best) best = cur;
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return best;
  }

  /// Shart bajarilgan kunlar soni.
  int countOn(bool Function(DateTime d) ok) =>
      days.keys.where((k) => ok(F.parseKey(k))).length;

  int streak(bool Function(DayLog? l) ok) => streakOn((d) => ok(peekDay(d)));
  int longestStreak(bool Function(DayLog? l) ok) =>
      longestOn((d) => ok(peekDay(d)));
  int countDays(bool Function(DayLog? l) ok) => countOn((d) => ok(peekDay(d)));

  /// "Faol kun": kunning kamida yarmi bajarilgan.
  bool activeDay(DateTime d) => dayScore(d) >= 0.5;

  int habitStreak(Habit h) => streak((l) => habitDone(l, h));
  int prayerStreak() =>
      streak((l) => (l?.prayers.length ?? 0) == Prayer.values.length);

  // ---------- Odatlar ----------

  void upsertHabit(Habit h) {
    final i = habits.indexWhere((e) => e.id == h.id);
    i >= 0 ? habits[i] = h : habits.add(h);
    _changed();
  }

  void removeHabit(Habit h) {
    habits.removeWhere((e) => e.id == h.id);
    _changed();
  }

  void reorderHabits(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    habits.insert(newIndex, habits.removeAt(oldIndex));
    _changed();
  }

  // ---------- Nafs ----------

  int get cleanDays {
    if (cleanSince == null) return 0;
    return F.dayOnly(DateTime.now()).difference(F.dayOnly(cleanSince!)).inDays;
  }

  int get bestCleanDays => cleanDays > bestClean ? cleanDays : bestClean;

  void logUrge(UrgeLog u) {
    urges.add(u);
    if (!u.resisted) {
      if (cleanDays > bestClean) bestClean = cleanDays;
      cleanSince = u.time;
    }
    _changed();
  }

  int get resistedCount => urges.where((e) => e.resisted).length;

  // ---------- Pul ----------

  void addTxn(Txn t) {
    txns.add(t);
    txns.sort((a, b) => b.date.compareTo(a.date));
    _changed();
  }

  void updateTxn() {
    txns.sort((a, b) => b.date.compareTo(a.date));
    _changed();
  }

  void removeTxn(Txn t) {
    txns.removeWhere((e) => e.id == t.id);
    _changed();
  }

  void setLimit(String cat, int v) {
    v <= 0 ? limits.remove(cat) : limits[cat] = v;
    _changed();
  }

  List<Txn> monthTxns(DateTime m) => txns
      .where((t) => t.date.year == m.year && t.date.month == m.month)
      .toList();

  /// Hozirgi umumiy balans: boshlang'ich summa + barcha kirim - barcha chiqim.
  int get balance =>
      openingBalance +
      txns.fold<int>(0, (a, t) => a + (t.income ? t.amount : -t.amount));

  /// Foydalanuvchi aytgan haqiqiy summaga moslash.
  void setActualBalance(int actual) {
    openingBalance += actual - balance;
    settings.balanceAsked = true;
    _changed();
  }

  void skipBalanceQuestion() {
    settings.balanceAsked = true;
    _changed();
  }

  // ---------- Shaxsiy kun tartibi ----------

  void _syncPrayerAdjust() {
    PrayerService.adjust = {
      for (final p in Prayer.values)
        if ((settings.prayerAdj[p.name] ?? 0) != 0) p: settings.prayerAdj[p.name]!,
    };
  }

  /// Tartib boshlanganidan beri necha hafta o'tdi (0 dan).
  int get routineWeek {
    final since = DateTime.fromMillisecondsSinceEpoch(settings.routineSince);
    final d = F.dayOnly(DateTime.now()).difference(F.dayOnly(since)).inDays;
    return d < 0 ? 0 : d ~/ 7;
  }

  bool isWorkDay(DateTime d) => settings.workDays.contains(d.weekday);

  /// Bu hafta rejadagi namozlar (bosqichma-bosqich o'tish).
  Set<Prayer> get prayerStage {
    if (!settings.prayerLadder) return Prayer.values.toSet();
    return switch (routineWeek) {
      0 => {Prayer.bomdod, Prayer.xufton},
      1 => {Prayer.bomdod, Prayer.shom, Prayer.xufton},
      _ => Prayer.values.toSet(),
    };
  }

  /// Bugungi yotish maqsadi (asta-sekin oldinga suriladi), yarim tundan daqiqa.
  int get effectiveBed {
    int norm(int m) => m < 12 * 60 ? m + 1440 : m; // yarim tundan keyingi vaqtlar
    final goal = norm(settings.bedGoal);
    if (!settings.bedGradual) return goal % 1440;
    final start = norm(settings.bedStart);
    final v = start - 15 * routineWeek;
    return (v < goal ? goal : v) % 1440;
  }

  // ---------- Kun rejasini moslash ----------

  void setPlanHidden(String id, bool hidden) {
    hidden ? planHidden.add(id) : planHidden.remove(id);
    _changed();
  }

  void setPlanTime(String id, int? minute) {
    minute == null ? planTimes.remove(id) : planTimes[id] = minute;
    _changed();
  }

  void upsertCustomStep(CustomStep c) {
    final i = customSteps.indexWhere((e) => e.id == c.id);
    i >= 0 ? customSteps[i] = c : customSteps.add(c);
    _changed();
  }

  void removeCustomStep(CustomStep c) {
    customSteps.removeWhere((e) => e.id == c.id);
    planTimes.remove('c_${c.id}');
    _changed();
  }

  void hideMany(Iterable<String> ids) {
    planHidden
      ..clear()
      ..addAll(ids);
    _changed();
  }

  void resetPlanLocal() {
    planHidden.clear();
    planTimes.clear();
    customSteps.clear();
  }

  void resetPlan() {
    resetPlanLocal();
    _changed();
  }

  // ---------- Maqsadlar ----------

  void upsertGoal(Goal g) {
    final i = goals.indexWhere((e) => e.id == g.id);
    i >= 0 ? goals[i] = g : goals.add(g);
    _changed();
  }

  void removeGoal(Goal g) {
    goals.removeWhere((e) => e.id == g.id);
    _changed();
  }

  void addToGoal(Goal g, int amount) {
    g.saved = (g.saved + amount).clamp(0, 1 << 52);
    _changed();
  }

  // ---------- Kunlik qo'shimchalar ----------

  void setExtra(DateTime d, String key, int? value) {
    final l = day(d);
    value == null ? l.extras.remove(key) : l.extras[key] = value;
    _changed();
  }

  void toggleExtra(DateTime d, String key) =>
      setExtra(d, key, day(d).flag(key) ? null : 1);

  static String weekKey(DateTime d) {
    final m = F.dayOnly(d).subtract(Duration(days: d.weekday - 1));
    return F.key(m);
  }

  void setWeekGoal(DateTime d, String text) {
    final k = weekKey(d);
    text.trim().isEmpty ? weekGoals.remove(k) : weekGoals[k] = text.trim();
    _changed();
  }

  // ---------- Sport ----------

  void logWorkout(WorkoutLog w) {
    workouts.add(w);
    final sport = habits.where((h) => h.id == 'sport');
    if (sport.isNotEmpty) {
      final h = sport.first;
      final d = day(w.date);
      d.habits[h.id] = (d.habits[h.id] ?? 0) < h.target
          ? h.target
          : d.habits[h.id]!;
    }
    _changed();
  }

  List<WorkoutLog> workoutsOn(DateTime d) =>
      workouts.where((w) => F.key(w.date) == F.key(d)).toList();

  // ---------- Sozlamalar ----------

  void updateSettings(void Function(Settings s) f, {bool reschedule = false}) {
    f(settings);
    _syncPrayerAdjust();
    _changed();
    if (reschedule) onScheduleChanged?.call();
  }
}

/// Holatni daraxt bo'ylab uzatish.
class AppScope extends InheritedNotifier<AppStore> {
  const AppScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
