import 'package:flutter/material.dart';
import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/wisdom.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/prayer.dart';
import 'counter.dart';
import 'day_cards.dart';
import 'plan_screen.dart';
import 'reflection.dart';
import 'sos.dart';
import 'workout.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _greeting(String name) {
    final h = _now.hour;
    final base = h < 5
        ? 'Xayrli tun'
        : h < 11
        ? 'Xayrli tong'
        : h < 17
        ? 'Xayrli kun'
        : 'Xayrli kech';
    return name.isEmpty ? base : '$base, $name';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final date = F.dayOnly(_now);
    final log = store.day(date);
    final score = store.dayScore(date);
    final w = Wisdom.forDay(date);

    return AppPage(
      title: _greeting(store.settings.name),
      subtitle: F.longDate(date),
      trailing: Pill(
        label: 'SOS',
        color: c.danger,
        onTap: () => openSos(context),
      ),
      children: [
        NowCard(now: _now),
        _PrayerCard(now: _now, log: log, date: date),
        Card0(
          padding: const EdgeInsets.fromLTRB(kPad, 14, kPad, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Bugungi natija',
                      style: T.subhead.copyWith(color: c.label),
                    ),
                  ),
                  Text(
                    '${(score * 100).round()}%',
                    style: T.subhead.copyWith(color: c.secondary),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ProgressLine(value: score, height: 6),
              const SizedBox(height: 10),
              Text(
                store.streakOn(store.activeDay) > 0
                    ? 'Streak: ${store.streakOn(store.activeDay)} kun ketma-ket faol'
                    : 'Kunning yarmini bajaring va streakni boshlang',
                style: T.footnote.copyWith(color: c.secondary),
              ),
            ],
          ),
        ),
        JumaSection(date: date, log: log, now: _now),
        FastingSection(date: date, log: log),
        if (_now.hour < 12) SleepSection(date: date, log: log),
        _TasksSection(date: date, log: log),
        // Ertalabki va kechki tartib kun rejasida qadam-baqadam bor; bu yerda faqat kunduzgi odatlar.
        _HabitsSection(date: date, log: log, slot: HabitSlot.day),
        if (_now.hour >= 12) SleepSection(date: date, log: log),
        Section(
          header: 'Kun yakuni',
          children: [
            Cell(
              leading: const Glyph(Icons.bedtime_outlined),
              title: 'Kechki hisob',
              subtitle: log.reflection == null
                  ? 'Bir daqiqa: bugunni sarhisob qiling'
                  : 'Yozildi',
              trailing: log.reflection == null
                  ? null
                  : const CheckDot(checked: true, size: 22),
              chevron: true,
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) => ReflectionScreen(date: date),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad + 8, 0, kPad + 8, 8),
          child: Column(
            children: [
              Text(
                '«${w.$1}»',
                textAlign: TextAlign.center,
                style: T.callout.copyWith(color: c.secondary, height: 1.4),
              ),
              const SizedBox(height: 4),
              Text(w.$2, style: T.footnote.copyWith(color: c.tertiary)),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- Namoz ----------------

class _PrayerCard extends StatelessWidget {
  const _PrayerCard({required this.now, required this.log, required this.date});
  final DateTime now;
  final DayLog log;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final times = PrayerService.forDate(store.city, date);
    final next = PrayerService.next(store.city, now);
    final cur = PrayerService.current(store.city, now);

    return Card0(
      padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Keyingi namoz',
                  style: T.footnote.copyWith(color: c.secondary),
                ),
              ),
              Icon(Icons.place_rounded, size: 12, color: c.secondary),
              const SizedBox(width: 3),
              Text(
                store.city.name,
                style: T.footnote.copyWith(color: c.secondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                next.prayer.label,
                style: T.title.copyWith(color: c.label, fontSize: 26),
              ),
              const SizedBox(width: 10),
              Text(
                F.time(next.time),
                style: T.title.copyWith(color: c.accent, fontSize: 26),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${F.duration(next.time.difference(now))}dan so\'ng',
            style: T.footnote.copyWith(color: c.secondary),
          ),
          const SizedBox(height: 18),
          Row(
            children: Prayer.values.map((p) {
              final t = times.times[p]!;
              final arrived = !t.isAfter(now);
              final done = log.prayers.contains(p);
              final qaza = store.isQaza(log, p);
              final isCur = p == cur;
              final idx = Prayer.values.indexOf(p);
              final end = p == Prayer.bomdod
                  ? times.sunrise
                  : (idx + 1 < Prayer.values.length ? times.times[Prayer.values[idx + 1]]! : DateTime(date.year, date.month, date.day + 1));
              final passed = end.isBefore(now);
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (!arrived && !done) {
                      toast(
                        context,
                        '${p.label} vaqti hali kirmagan (${F.time(t)})',
                      );
                      return;
                    }
                    tick();
                    if (done || !passed) {
                      store.togglePrayer(date, p);
                      return;
                    }
                    _askQaza(context, store, date, p);
                  },
                  child: Column(
                    children: [
                      Text(
                        p.label,
                        style: T.caption.copyWith(
                          color: isCur
                              ? c.accent
                              : (arrived ? c.label : c.secondary),
                          fontWeight: isCur ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      CheckDot(checked: done, size: 30, disabled: !arrived, color: qaza ? c.secondary : null),
                      const SizedBox(height: 8),
                      Text(
                        qaza ? 'qazo' : (passed && !done ? 'o\'tdi' : F.time(t)),
                        style: T.caption.copyWith(
                          color: passed && !done ? c.danger : c.secondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Pressable(
            onTap: () => _editDebt(context, store),
            child: Row(children: [
              Icon(Icons.history_rounded, size: 16, color: c.secondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  store.settings.qazaDebt == 0 ? 'Qazo hisobi' : 'Qazo qarzi: ${store.settings.qazaDebt} ta',
                  style: T.footnote.copyWith(color: store.settings.qazaDebt == 0 ? c.secondary : c.label),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 18, color: c.tertiary),
            ]),
          ),
        ],
      ),
    );
  }
}

Future<void> _askQaza(BuildContext context, AppStore store, DateTime date, Prayer p) async {
  final i = await showActions(
    context,
    title: '${p.label} vaqti o\'tib ketgan',
    actions: const [('Qazo qilib o\'qidim', false), ('Vaqtida o\'qigandim', false), ('Hali o\'qimadim: qarzga yozish', true)],
  );
  if (i == null) return;
  if (i == 2) {
    store.setQazaDebt(store.settings.qazaDebt + 1);
    if (context.mounted) toast(context, 'Qazo qarziga qo\'shildi. Imkon bo\'lishi bilan o\'qing.');
    return;
  }
  store.markPrayer(date, p, qaza: i == 0);
}

/// Qazo qarzi: eski o'qilmagan namozlar soni, har qazo o'qiganda kamayadi.
Future<void> _editDebt(BuildContext context, AppStore store) async {
  final d = store.settings.qazaDebt;
  final i = await showActions(
    context,
    title: d == 0
        ? 'Qazo qarzi yo\'q. O\'tgan o\'qilmagan namozlaringiz bo\'lsa, sonini kiriting — har qazo o\'qiganda kamaytirasiz.'
        : 'Qazo qarzi: $d ta. Qazoni imkon bo\'lishi bilan o\'qing; har qazo farzni niyat qilib o\'qing.',
    actions: [
      if (d > 0) ('1 ta qazo o\'qidim (−1)', false),
      if (d >= 5) ('5 ta qazo o\'qidim (bir kunlik, −5)', false),
      ('Qarzga qo\'shish (+1)', false),
      ('Sonini kiritish', false),
    ],
  );
  if (i == null || !context.mounted) return;
  final opts = [if (d > 0) -1, if (d >= 5) -5, 1, 0];
  final o = opts[i];
  if (o != 0) {
    store.setQazaDebt(d + o);
    if (o < 0) toast(context, 'Alloh qabul qilsin! Qoldi: ${store.settings.qazaDebt} ta');
    return;
  }
  final v = await askText(context, title: 'Nechta qazo namoz bor?', hint: 'Masalan: 30');
  final n = int.tryParse((v ?? '').replaceAll(RegExp(r'\D'), ''));
  if (n != null) store.setQazaDebt(n);
}

// ---------------- Asosiy 3 ish ----------------

class _TasksSection extends StatelessWidget {
  const _TasksSection({required this.date, required this.log});
  final DateTime date;
  final DayLog log;

  static const max = 3;

  Future<void> _add(BuildContext context) async {
    final store = AppScope.read(context);
    final t = await askText(
      context,
      title: 'Yangi ish',
      hint: 'Masalan, hisobotni tugatish',
    );
    if (t != null) store.addTask(date, t);
  }

  Future<void> _menu(BuildContext context, Task t) async {
    final store = AppScope.read(context);
    final i = await showActions(
      context,
      title: t.title,
      actions: [
        ('Tahrirlash', false),
        ('Ertaga ko\'chirish', false),
        ('O\'chirish', true),
      ],
    );
    if (!context.mounted) return;
    switch (i) {
      case 0:
        final v = await askText(context, title: 'Tahrirlash', initial: t.title);
        if (v != null) store.renameTask(t, v);
      case 1:
        store.moveTaskToTomorrow(date, t);
        toast(context, 'Ertangi rejaga o\'tkazildi');
      case 2:
        store.removeTask(date, t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final done = log.tasks.where((t) => t.done).length;
    final rows = <Widget>[
      for (final t in log.tasks)
        Cell(
          leading: CheckDot(checked: t.done),
          title: t.title,
          strike: t.done,
          onTap: () {
            tick();
            store.toggleTask(date, t);
          },
          onLongPress: () => _menu(context, t),
        ),
      if (log.tasks.length < max)
        Cell(
          leading: Icon(Icons.add_circle_rounded, color: c.accent, size: 24),
          title: log.tasks.isEmpty
              ? 'Birinchi ishni qo\'shing'
              : 'Ish qo\'shish',
          titleColor: c.accent,
          onTap: () => _add(context),
        ),
    ];
    return Section(
      header: 'Asosiy 3 ish',
      headerTrailing: log.tasks.isEmpty
          ? null
          : Text(
              '$done / ${log.tasks.length}',
              style: T.sectionHeader.copyWith(color: c.secondary),
            ),
      footer: log.tasks.isEmpty
          ? 'Ko\'p reja emas, aniq reja. Bugun albatta bajariladigan 3 ta ishni yozing.'
          : 'Ustiga bosib turing: tahrirlash, ertaga ko\'chirish yoki o\'chirish.',
      dividerIndent: kPad + 36,
      children: rows,
    );
  }
}

// ---------------- Odatlar ----------------

class _HabitsSection extends StatelessWidget {
  const _HabitsSection({
    required this.date,
    required this.log,
    required this.slot,
  });
  final DateTime date;
  final DayLog log;
  final HabitSlot slot;

  static const _headers = {
    HabitSlot.morning: 'Ertalabki tartib',
    HabitSlot.day: 'Odatlar',
    HabitSlot.evening: 'Kechki tartib',
  };

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final list = store.habitsIn(slot);
    final done = list.where((h) => store.habitDone(log, h)).length;
    final rows = <Widget>[
      for (final h in list) _row(context, store, h),
      if (slot == HabitSlot.day) _workoutRow(context, store),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Section(
      header: _headers[slot],
      headerTrailing: list.isEmpty
          ? null
          : Text(
              '$done / ${list.length}',
              style: T.sectionHeader.copyWith(
                color: done == list.length ? c.accent : c.secondary,
              ),
            ),
      dividerIndent: kPad + 38,
      children: rows,
    );
  }

  Widget _workoutRow(BuildContext context, AppStore store) {
    final c = context.c;
    final today = store.workoutsOn(date);
    final mins = today.fold<int>(0, (a, w) => a + w.seconds) ~/ 60;
    return Cell(
      leading: Glyph(
        Icons.timer_outlined,
        color: today.isEmpty ? c.accent : c.accent,
      ),
      title: today.isEmpty ? 'Mashq boshlash' : 'Mashq qilindi',
      titleColor: today.isEmpty ? c.accent : null,
      subtitle: today.isEmpty
          ? 'Uy sharoitida 4–20 daqiqa, taymer bilan'
          : '${today.length} marta, $mins daqiqa',
      chevron: true,
      onTap: () => openWorkouts(context),
    );
  }

  Widget _row(BuildContext context, AppStore store, Habit h) {
    final c = context.c;
    final v = log.habits[h.id] ?? 0;
    final done = v >= h.target;
    if (h.isCounter) {
      return Cell(
        leading: Glyph(h.iconData, color: done ? c.accent : c.secondary),
        title: h.title,
        subtitle: '$v / ${h.target} ${h.unit}'.trim(),
        trailing: done
            ? const CheckDot(checked: true)
            : SizedBox(width: 44, child: ProgressLine(value: v / h.target)),
        chevron: true,
        onTap: () => openCounter(context, h, date),
      );
    }
    return Cell(
      leading: Glyph(h.iconData, color: done ? c.accent : c.secondary),
      title: h.title,
      strike: done && h.slot != HabitSlot.day,
      subtitle: h.unit.isEmpty ? null : '${h.target} ${h.unit}',
      trailing: CheckDot(checked: done),
      onTap: () {
        tick();
        store.setHabitCount(date, h, done ? 0 : h.target);
      },
    );
  }
}
