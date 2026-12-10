import 'package:flutter/material.dart';

import '../core/format.dart';
import '../services/prayer.dart';
import 'models.dart';
import 'store.dart';
import 'workouts.dart';

enum StepKind { prayer, habit, workout, walk, planTasks, task, reflection, weekly, extra }

/// Kun rejasidagi bitta qadam: qachon, nima, qanday.
class PlanStep {
  PlanStep({
    required this.id,
    required this.time,
    required this.title,
    required this.how,
    required this.icon,
    required this.kind,
    required this.done,
    this.until,
    this.fixed = false,
    this.custom = false,
    this.prayer,
    this.habit,
    this.workout,
    this.task,
    this.extraKey,
    this.dayOffset = 0,
    this.qaza = false,
  });

  final String id;
  DateTime time;
  final String title;
  final String how;
  final IconData icon;
  final StepKind kind;
  final bool done;

  /// Vaqti qat'iy qadam (namoz, saharlik, iftor). Faqat shularning vaqti "o'tib ketishi" mumkin.
  final bool fixed;

  /// Foydalanuvchi qo'shgan qadam.
  final bool custom;

  /// Bugun o'tkazib yuborilgan.
  bool skipped = false;

  /// Qat'iy qadam shu vaqtgacha amal qiladi.
  DateTime? until;
  final Prayer? prayer;
  final Habit? habit;
  final Workout? workout;
  final Task? task;
  final String? extraKey;

  /// Belgi qaysi kunga yoziladi (payshanba kechasi qilingan juma amali juma kuniga).
  final int dayOffset;

  /// Namoz vaqtidan keyin (qazo qilib) o'qilgan.
  final bool qaza;

  String get actionLabel => switch (kind) {
    StepKind.workout => 'Mashqni boshlash',
    StepKind.planTasks => 'Vazifa yozish',
    StepKind.reflection => 'Hisobni yozish',
    StepKind.weekly => 'Tahlilni ochish',
    StepKind.prayer => 'O\'qidim',
    StepKind.habit when (habit?.target ?? 1) > 1 => 'Sanashni boshlash',
    _ => 'Bajardim',
  };
}

class DayPlan {
  DayPlan(this.steps, this.now);
  final List<PlanStep> steps;
  final DateTime now;

  bool _pending(PlanStep s) => !s.done && !s.skipped;

  int get doneCount => steps.where((s) => s.done).length;
  int get total => steps.where((s) => !s.skipped).length;

  /// Faqat vaqti qat'iy qadamlar "o'tib ketadi" (masalan, namoz vaqti chiqib ketishi).
  /// Erkin qadamlar (kitob, mashq...) kun bo'yi bajarilishi mumkin.
  bool isMissed(PlanStep s) =>
      s.fixed && _pending(s) && (s.until ?? s.time.add(const Duration(hours: 3))).isBefore(now);

  /// Namoz vaqti kirgach shuncha vaqt "HOZIR" bo'lib turadi, keyin boshqa ishlarga yo'l beradi.
  static const focusWindow = Duration(minutes: 40);

  bool _inFocus(PlanStep s) =>
      s.fixed && _pending(s) && !s.time.isAfter(now) && !isMissed(s) && now.isBefore(s.time.add(focusWindow));

  /// Vaqti hali chiqmagan, lekin 40 daqiqalik "HOZIR" oynasi o'tgan o'qilmagan namoz.
  PlanStep? get openFixed {
    for (final s in steps) {
      if (s.fixed && _pending(s) && !s.time.isAfter(now) && !isMissed(s) && !_inFocus(s)) return s;
    }
    return null;
  }

  /// Bugun vaqti chiqib ketgan, o'qilmagan namozlar (qazo qilish kerak).
  List<PlanStep> get missedPrayers => steps.where((s) => s.kind == StepKind.prayer && isMissed(s)).toList();

  /// Hozir nima qilish kerak:
  /// 1) vaqti yangi kirgan namoz (birinchi 40 daqiqa) yoki saharlik/iftor;
  /// 2) bo'lmasa, vaqti o'tgan bajarilmagan erkin qadamlarning eng so'nggisi;
  /// 3) bo'lmasa, eng yaqin keyingi qadam.
  PlanStep? get current {
    for (final s in steps) {
      if (_inFocus(s)) return s;
    }
    for (final s in steps) {
      if (!s.fixed && _pending(s) && !s.time.isAfter(now) && !isLate(s)) return s;
    }
    for (final s in steps) {
      if (_pending(s) && s.time.isAfter(now)) return s;
    }
    return null;
  }

  /// Hozirgidan keyin vaqti keladigan eng yaqin qadam.
  PlanStep? upcoming([PlanStep? except]) {
    for (final s in steps) {
      if (_pending(s) && s.time.isAfter(now) && s != except) return s;
    }
    return null;
  }

  /// Erkin qadam keyingi erkin qadam boshlanguncha "hozir" bo'ladi; undan keyin "bajarilmadi".
  /// Baribir keyin ham belgilash mumkin (esdan chiqqan bo'lsa).
  bool isLate(PlanStep s) {
    if (s.fixed || !_pending(s) || s.time.isAfter(now)) return false;
    for (final t in steps) {
      if (!t.fixed && t.time.isAfter(s.time) && !t.time.isAfter(now)) return true;
    }
    return false;
  }

  /// Bajarilmay qolgan erkin qadamlar soni.
  int get waitingCount => steps.where(isLate).length;

  // ---------------- Qurish ----------------

  static DayPlan build(AppStore store, DateTime date, {DateTime? now, bool applyHidden = true}) {
    now ??= DateTime.now();
    final d = F.dayOnly(date);
    final s = store.settings;
    final log = store.peekDay(d) ?? DayLog();
    final tomorrowLog = store.peekDay(d.add(const Duration(days: 1))) ?? DayLog();
    final pt = PrayerService.forDate(store.city, d);
    final t = pt.times;
    DateTime at(int min) => DateTime(d.year, d.month, d.day, min ~/ 60, min % 60);
    DateTime plus(DateTime x, int min) => x.add(Duration(minutes: min));
    DateTime later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;
    final endOfDay = at(23 * 60 + 59);
    final work = store.isWorkDay(d);
    final stage = store.prayerStage;
    final steps = <PlanStep>[];
    final used = <String>{};

    Habit? habit(String id) {
      for (final h in store.habits) {
        if (h.id == id) return h;
      }
      return null;
    }

    void addHabit(Habit? h, DateTime time) {
      if (h == null || used.contains(h.id) || h.id == 'sport') return;
      used.add(h.id);
      steps.add(PlanStep(
        id: 'h_${h.id}',
        time: time,
        title: h.target > 1 ? '${h.title} · ${h.target} ${h.unit}' : h.title,
        how: howFor(h),
        icon: Habit.icons[h.icon] ?? Icons.check_circle_outline_rounded,
        kind: StepKind.habit,
        habit: h,
        done: store.habitDone(log, h),
      ));
    }

    void addExtra(String key, String title, String how, IconData icon, DateTime time,
        {DateTime? until, bool fixed = false, int dayOffset = 0, String? id}) {
      final l = dayOffset == 1 ? tomorrowLog : log;
      steps.add(PlanStep(
        id: id ?? 'x_$key',
        time: time,
        until: until,
        title: title,
        how: how,
        icon: icon,
        kind: StepKind.extra,
        extraKey: key,
        fixed: fixed,
        dayOffset: dayOffset,
        done: l.flag(key),
      ));
    }

    // ---------- Namozlar (bosqichga qarab) ----------
    final prayerUntil = {
      Prayer.bomdod: pt.sunrise,
      Prayer.peshin: t[Prayer.asr]!,
      Prayer.asr: t[Prayer.shom]!,
      Prayer.shom: t[Prayer.xufton]!,
      Prayer.xufton: endOfDay,
    };
    final friday = d.weekday == DateTime.friday;
    for (final p in Prayer.values) {
      if (!stage.contains(p)) continue;
      final juma = friday && p == Prayer.peshin;
      steps.add(PlanStep(
        id: 'p_${p.name}',
        time: t[p]!,
        until: prayerUntil[p],
        title: juma ? 'Juma namozi' : '${p.label} namozi',
        how: juma
            ? 'Masjidda jamoat bilan. Xutbani jim tinglang. 4 rakat sunnat, 2 rakat farz, 4 rakat sunnat.'
            : prayerHow(p, atWork: work && (p == Prayer.peshin || p == Prayer.asr)),
        icon: Icons.mosque_outlined,
        kind: StepKind.prayer,
        fixed: true,
        prayer: p,
        done: log.prayers.contains(p),
        qaza: store.isQaza(log, p),
      ));
    }

    // ---------- Ertalab ----------
    final wake = at(work ? s.wakeMin : s.restWakeMin);
    final fajr = t[Prayer.bomdod]!;
    final fasting = log.flag(Extra.fast);
    if (fasting) {
      addExtra('sahar', 'Saharlik', 'Bomdod kirguncha yeb-iching, ko\'proq suv iching. Niyat: «Bugungi ro\'zani tutishni niyat qildim».',
          Icons.restaurant_outlined, plus(fajr, -40), until: fajr, fixed: true);
    }
    addExtra('up', 'Turish', 'Budilnik chalishi bilan darhol turing. Telefonni ochmang: avval yuzni sovuq suv bilan yuving.',
        Icons.alarm_rounded, wake, id: 'up');
    addHabit(habit('m_wash'), plus(wake, 3));
    addHabit(habit('m_teeth'), plus(wake, 3));
    if (friday && !s.guslThursday) {
      addExtra(Extra.jumaGusl, 'Juma g\'usli', 'Uyda, ishga chiqishdan oldin, bomdod vaqti kirgach (juma sunnati shunda hosil bo\'ladi). Niyat, og\'iz va burunni chayish, butun badanni yuvish — 10 daqiqa. Keyin bomdod, toza kiyim, xushbo\'y.',
          Icons.shower_outlined, later(fajr, plus(wake, 4)));
    }
    final t0 = later(plus(fajr, 10), plus(wake, 15));
    addHabit(habit('quran'), t0);
    addHabit(habit('zikr'), plus(t0, 10));
    if (work) {
      steps.add(PlanStep(
        id: 'mworkout',
        time: plus(t0, 20),
        title: 'Ertalabki badantarbiya',
        how: '${F.duration(Duration(seconds: Workout.byId('morning').totalSeconds))}. Uyquni qochiradi, kun tetik o\'tadi.',
        icon: Icons.directions_run_rounded,
        kind: StepKind.workout,
        workout: Workout.byId('morning'),
        done: store.workoutsOn(d).any((w) => w.workoutId == 'morning'),
      ));
    }
    addHabit(habit('m_bed'), plus(t0, 28));
    addHabit(habit('m_water'), plus(t0, 28));
    for (final h in store.habitsIn(HabitSlot.morning)) {
      addHabit(h, plus(t0, 32));
    }

    // ---------- Ish yoki dam olish kuni ----------
    final home = at(s.homeMin);
    final planTime = work ? plus(at(s.leaveMin), 30) : plus(wake, 90);
    if (work) {
      addExtra('leave', 'Ishga chiqish', 'Kalit, sumka, quvvatlagich. Yo\'lda istig\'for yoki foydali audio tinglang.',
          Icons.work_outline_rounded, at(s.leaveMin), id: 'leave');
    }
    steps.add(PlanStep(
      id: 'plan',
      time: planTime,
      title: work ? 'Bugungi 3 ta muhim ishni yozing' : 'Bugungi 3 ta ishni yozing (uy, oila)',
      how: work
          ? 'Eng muhim 3 ta ishni yozing. Ishda har 50 daqiqada 5 daqiqa turing, suv iching, ko\'zni dam oldiring.'
          : 'Dam olish kuni ham reja kerak: uy, oila va o\'zingiz uchun bittadan ish.',
      icon: Icons.edit_note_rounded,
      kind: StepKind.planTasks,
      done: log.tasks.isNotEmpty,
    ));
    final taskSlots = work
        ? [plus(planTime, 30), plus(planTime, 120), plus(t[Prayer.peshin]!, 30)]
        : [at(10 * 60), at(11 * 60 + 30), at(15 * 60)];
    for (var i = 0; i < log.tasks.length && i < 6; i++) {
      final tk = log.tasks[i];
      steps.add(PlanStep(
        id: 't_${tk.id}',
        time: i < taskSlots.length ? taskSlots[i] : plus(taskSlots.last, 40 * (i - 2)),
        title: tk.title,
        how: i == 0
            ? 'Eng muhim ish. Telefonni chetga qo\'ying va 25 daqiqa faqat shu bilan shug\'ullaning.'
            : 'Boshlash uchun birinchi kichik qadamni qiling. Tugatgach belgilang.',
        icon: Icons.task_alt_rounded,
        kind: StepKind.task,
        task: tk,
        done: tk.done,
      ));
    }

    // ---------- Juma ----------
    final shom = t[Prayer.shom]!;
    if (friday) {
      final peshin = t[Prayer.peshin]!;
      addExtra(Extra.jumaKahf, 'Kahf surasi', 'Juma kuni (payshanba shomidan juma shomigacha) Kahf surasini o\'qish sunnat. Bo\'lib-bo\'lib o\'qisa ham bo\'ladi.',
          Icons.menu_book_outlined, plus(peshin, -60));
      addExtra(Extra.jumaEarly, 'Juma namoziga erta borish', 'Masjidga erta boring, oldingi saflarda o\'tiring.',
          Icons.mosque_outlined, plus(peshin, -40));
      addExtra(Extra.jumaSalovot, 'Ko\'p salovot', '«Allohumma solli \'ala Muhammad» — kamida 100 marta.',
          Icons.blur_circular_rounded, plus(t[Prayer.asr]!, 15));
    }
    if (d.weekday == DateTime.thursday) {
      addExtra(Extra.jumaKahf, 'Kahf surasi (juma kechasi)', 'Shomdan keyin juma kechasi boshlanadi. Hozir o\'qisangiz ham juma sunnati hisoblanadi.',
          Icons.menu_book_outlined, plus(shom, 30), dayOffset: 1, id: 'x_kahf_thu');
    }

    // ---------- Kechqurun ----------
    if (fasting) {
      addExtra('iftor', 'Iftor', 'Xurmo yoki suv bilan oching. Duo: «Allohumma laka sumtu...». Keyin shom namozi.',
          Icons.restaurant_outlined, shom, until: plus(shom, 60), fixed: true);
    }
    if (work) {
      addExtra('home', 'Uyga keldim: telefon joyiga', 'Telefonni eshik oldidagi joyiga qo\'ying. Ovqat va oila vaqti telefonsiz o\'tsin.',
          Icons.home_outlined, home, id: 'home');
    }
    final eve = work ? home : at(16 * 60);
    addHabit(habit('family'), plus(eve, 30));
    addHabit(habit('house'), work ? plus(eve, 60) : at(10 * 60 + 30));
    final wk = workoutFor(store, d);
    if (wk == null) {
      steps.add(PlanStep(
        id: 'walk',
        time: later(plus(t[Prayer.asr]!, 15), at(15 * 60)),
        title: 'Yurish: 30 daqiqa',
        how: 'Toza havoda piyoda yuring. Oila bilan birga bo\'lsa yanada yaxshi.',
        icon: Icons.directions_walk_rounded,
        kind: StepKind.walk,
        done: log.flag('walk') || store.workoutsOn(d).isNotEmpty,
      ));
    } else {
      steps.add(PlanStep(
        id: 'workout',
        time: plus(eve, 80),
        title: 'Mashq: ${wk.title}',
        how: '${F.duration(Duration(seconds: wk.totalSeconds))} · ${wk.exercises.map((e) => Exercise.all[e]?.name ?? e).toSet().join(', ')}. '
            'Telefonni yerga qo\'ying, taymer o\'zi aytadi qachon qaysi mashq va qachon dam.',
        icon: Icons.fitness_center_rounded,
        kind: StepKind.workout,
        workout: wk,
        done: store.workoutsOn(d).any((w) => w.workoutId != 'morning'),
      ));
    }
    var dayT = work ? plus(eve, 110) : at(14 * 60);
    for (final h in store.habitsIn(HabitSlot.day)) {
      addHabit(h, dayT);
      dayT = plus(dayT, 15);
    }
    if (d.weekday == DateTime.sunday) {
      steps.add(PlanStep(
        id: 'weekly',
        time: at(20 * 60),
        title: 'Hafta tahlili',
        how: 'O\'tgan haftani ko\'ring va keyingi haftaga bitta aniq maqsad qo\'ying.',
        icon: Icons.insights_rounded,
        kind: StepKind.weekly,
        done: store.weekGoals.containsKey(AppStore.weekKey(d.add(const Duration(days: 1)))),
      ));
    }

    // ---------- Uyquga tayyorgarlik ----------
    final bedMin = store.effectiveBed;
    final bed = bedMin < 12 * 60 ? at(bedMin).add(const Duration(days: 1)) : at(bedMin);
    steps.add(PlanStep(
      id: 'reflection',
      time: plus(bed, -90),
      title: 'Kechki hisob',
      how: '1 daqiqa: bugun nima yaxshi bo\'ldi, nimaga shukr qilasiz, ertaga nimani yaxshilaysiz.',
      icon: Icons.menu_book_outlined,
      kind: StepKind.reflection,
      done: log.reflection != null,
    ));
    addHabit(habit('e_clothes'), plus(bed, -75));
    for (final h in store.habitsIn(HabitSlot.evening)) {
      if (const ['e_shower', 'e_teeth', 'e_phone'].contains(h.id)) continue;
      addHabit(h, plus(bed, -70));
    }
    if (d.weekday == DateTime.thursday && s.guslThursday) {
      addExtra(Extra.jumaGusl, 'G\'usl (juma uchun)', 'Butun badanni yuving. Eslatma: Hanafiy mazhabida juma sunnati juma kuni qilingan g\'usl bilan hosil bo\'ladi.',
          Icons.shower_outlined, plus(bed, -65), dayOffset: 1, id: 'x_gusl_thu');
    }
    addHabit(habit('e_shower'), plus(bed, -60));
    addHabit(habit('e_teeth'), plus(bed, -45));
    addHabit(habit('e_phone'), plus(bed, -30));
    addExtra('sleep', 'Uxlash', 'Chiroqni o\'chiring, o\'ng yonboshga yoting. Oyatal kursi, 33 Subhanalloh, 33 Alhamdulillah, 34 Allohu akbar.',
        Icons.bedtime_outlined, bed, id: 'sleep');

    // ---------- Foydalanuvchi qadamlari va sozlamalar ----------
    for (final c in store.customSteps) {
      final key = 'c_${c.id}';
      steps.add(PlanStep(
        id: key,
        time: at(c.minute),
        title: c.title,
        how: c.how.isEmpty ? 'Bajaring va belgilang.' : c.how,
        icon: Icons.push_pin_outlined,
        kind: StepKind.extra,
        extraKey: key,
        custom: true,
        done: log.flag(key),
      ));
    }

    final out = <PlanStep>[];
    for (final st in steps) {
      if (applyHidden && !st.fixed && store.planHidden.contains(st.id)) continue;
      final m = store.planTimes[st.id];
      if (m != null && !st.fixed) {
        final span = st.until?.difference(st.time);
        st.time = at(m);
        if (span != null) st.until = st.time.add(span);
      }
      st.skipped = log.flag('skip_${st.id}');
      out.add(st);
    }
    out.sort((a, b) => a.time.compareTo(b.time));
    return DayPlan(out, now);
  }

  /// Sozlash sahifasi uchun: haftaning barcha kunlaridagi qadamlar (yashirilganlari ham), soat bo'yicha.
  static List<PlanStep> catalog(AppStore store, DateTime anyDay) {
    final d = F.dayOnly(anyDay);
    final monday = DateTime(d.year, d.month, d.day - (d.weekday - 1));
    final seen = <String>{};
    final out = <PlanStep>[];
    for (var i = 0; i < 7; i++) {
      final day = DateTime(monday.year, monday.month, monday.day + i);
      final p = build(store, day, now: day, applyHidden: false);
      for (final s in p.steps) {
        if (s.id.startsWith('t_') || !seen.add(s.id)) continue;
        out.add(s);
      }
    }
    int m(DateTime x) {
      final v = x.hour * 60 + x.minute;
      return v < 4 * 60 ? v + 1440 : v; // yarim tundan keyingi qadamlar oxirida
    }

    out.sort((a, b) => m(a.time).compareTo(m(b.time)));
    return out;
  }

  /// "Yengil" rejimda qoladigan asosiy qadamlar (namozlardan tashqari).
  static const coreIds = {
    'up', 'h_m_teeth', 'h_quran', 'plan', 'home', 'workout', 'walk',
    'reflection', 'h_e_teeth', 'h_e_phone', 'sleep',
  };

  static Set<String> easyHide(AppStore store, DateTime d) => catalog(store, d)
      .where((s) => !s.fixed && !s.custom && !coreIds.contains(s.id) && !s.id.startsWith('x_'))
      .map((s) => s.id)
      .toSet();

  /// Hafta kuniga qarab kechki mashq. Dam olish kunida yurish.
  static Workout? workoutFor(AppStore store, DateTime d) {
    if (!store.isWorkDay(d)) return null;
    final beginner = store.workouts.where((w) => w.workoutId != 'morning').length < 8;
    const easy = ['starter', 'core', 'starter', 'upper', 'starter', 'core', 'starter'];
    const normal = ['cross', 'core', 'upper', 'tabata', 'starter', 'cross', 'core'];
    return Workout.byId((beginner ? easy : normal)[d.weekday - 1]);
  }

  static String prayerHow(Prayer p, {bool atWork = false}) {
    final base = switch (p) {
      Prayer.bomdod => 'Tahorat oling. 2 rakat sunnat, 2 rakat farz. Keyin tasbeh va duo.',
      Prayer.peshin => '4 rakat sunnat, 4 rakat farz, 2 rakat sunnat.',
      Prayer.asr => '4 rakat farz. Kechiktirmang: quyosh sarg\'aymasdan o\'qing.',
      Prayer.shom => '3 rakat farz, 2 rakat sunnat. Shom vaqti qisqa, darhol o\'qing.',
      Prayer.xufton => '4 rakat farz, 2 rakat sunnat, 3 rakat vitr.',
    };
    return atWork ? '$base Ishda: tahorat oling, toza burchak toping — 10 daqiqa yetadi.' : base;
  }

  static String howFor(Habit h) => switch (h.id) {
    'm_bed' => 'Ko\'rpani yoying, yostiqni joyiga qo\'ying. 1 daqiqa — kunning birinchi g\'alabasi.',
    'm_teeth' => '2 daqiqa: yuqori va pastki tishlar, ichki tomoni, til. Misvok ham sunnat.',
    'm_wash' => 'Sovuq suv bilan yuz yuving va tahorat oling. Uyqu qochadi.',
    'm_water' => 'Ikki stakan suv iching. Tana kechasi suvsizlanadi, charchoq kamayadi.',
    'quran' => 'Mushafni oching, to\'xtagan joyingizdan o\'qing, keyin tarjimasini o\'qing. Joyni belgilab qo\'ying.',
    'zikr' => 'Subhanalloh 33, Alhamdulillah 33, Allohu akbar 34 — yoki 100 marta Astag\'firulloh.',
    'read' => '10 daqiqa telefonsiz kitob o\'qing. Bir sahifa bo\'lsa ham yetarli.',
    'family' => 'Telefonni boshqa xonaga qo\'ying. Ayolingiz bilan choy iching, kuni qanday o\'tganini so\'rang va eshiting.',
    'house' => 'Bitta ish: idish yuvish, axlat chiqarish, xonani yig\'ishtirish yoki ayolingizga yordam. 15 daqiqa.',
    'e_shower' => 'Iliq dush 5–10 daqiqa. Toza tana — yaxshi uyqu.',
    'e_teeth' => 'Yotishdan oldin 2 daqiqa tish yuving.',
    'e_clothes' => 'Ertangi kiyim, sumka va kalitni bir joyga qo\'ying. Ertalab vaqt va asab tejaladi.',
    'e_phone' => 'Telefonni yotoqxonadan tashqarida quvvatga qo\'ying. Tungi bloklash ishlaydi. Yotoqda telefon — nafs uchun ochiq eshik.',
    'sport' => 'Bugungi mashqni taymer bilan bajaring.',
    _ => h.target > 1 ? 'Bugun ${h.target} ${h.unit}. Bajargach belgilang.' : 'Bajaring va belgilang.',
  };
}
