import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/heatmap.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/plan.dart';
import '../data/store.dart';
import 'protect.dart';
import 'sos.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final now = F.dayOnly(DateTime.now());
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final week = List.generate(7, (i) => monday.add(Duration(days: i)));

    bool prayOk(DayLog? l) => (l?.prayers.length ?? 0) == Prayer.values.length;
    double prayVal(DateTime d) =>
        (store.peekDay(d)?.prayers.length ?? 0) / Prayer.values.length;

    return AppPage(
      title: 'Odatlar',
      trailing: IconBtn(
        Icons.add_rounded,
        color: c.accent,
        onTap: () => editHabit(context, null),
      ),
      children: [
        Card0(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Faollik', style: T.headline.copyWith(color: c.label)),
              const SizedBox(height: 2),
              Text(
                'Har katak bir kun. Qanchalik to\'q bo\'lsa, shuncha ko\'p bajarilgan.',
                style: T.footnote.copyWith(color: c.secondary),
              ),
              const SizedBox(height: 16),
              Heatmap(
                value: store.dayScore,
                onTapDay: (d) => showDayInfo(
                  context,
                  d,
                  '${(store.dayScore(d) * 100).round()}% bajarilgan',
                ),
              ),
              const SizedBox(height: 18),
              StreakStats(
                current: store.streakOn(store.activeDay),
                best: store.longestOn(store.activeDay),
                total: store.countOn(store.activeDay),
              ),
            ],
          ),
        ),
        const _CleanCard(),
        Section(
          header: 'Shu hafta',
          footer:
              'Odatni bosing: uning kataklari, streaklari va sozlamalari ochiladi.',
          children: [
            _WeekHeader(week: week, today: now),
            _WeekRow(
              title: 'Besh vaqt namoz',
              icon: Icons.schedule_rounded,
              week: week,
              today: now,
              value: prayVal,
              streak: store.prayerStreak(),
              onTap: () => Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (_) => HabitDetailScreen(
                    title: 'Besh vaqt namoz',
                    ok: prayOk,
                    value: prayVal,
                    extra: const _PrayerBreakdown(),
                  ),
                ),
              ),
            ),
            for (final h in store.habits)
              _WeekRow(
                title: h.title,
                icon: h.iconData,
                week: week,
                today: now,
                value: (d) => ((store.peekDay(d)?.habits[h.id] ?? 0) / h.target)
                    .clamp(0, 1)
                    .toDouble(),
                streak: store.habitStreak(h),
                onTap: () => Navigator.of(context).push(
                  CupertinoPageRoute(
                    builder: (_) => HabitDetailScreen.habit(habitId: h.id),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------- Odat sahifasi: kataklar va streaklar ----------------

class HabitDetailScreen extends StatelessWidget {
  const HabitDetailScreen({
    super.key,
    required this.title,
    required this.ok,
    required this.value,
    this.extra,
  }) : habitId = null;
  const HabitDetailScreen.habit({super.key, required this.habitId})
    : title = '',
      ok = null,
      value = null,
      extra = null;

  final String? habitId;
  final String title;
  final bool Function(DayLog? l)? ok;
  final double Function(DateTime d)? value;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;

    var title = this.title;
    var ok = this.ok;
    var value = this.value;
    Habit? habit;
    if (habitId != null) {
      final found = store.habits.where((e) => e.id == habitId);
      if (found.isEmpty) return const Scaffold(); // o'chirilgan
      habit = found.first;
      final h = habit;
      title = h.title;
      ok = (l) => store.habitDone(l, h);
      value = (d) => ((store.peekDay(d)?.habits[h.id] ?? 0) / h.target)
          .clamp(0, 1)
          .toDouble();
    }
    final okFn = ok!;
    final valueFn = value!;
    final now = F.dayOnly(DateTime.now());
    final last30 = List.generate(
      30,
      (i) => DateTime(now.year, now.month, now.day - i),
    );
    final rate30 = last30.where((d) => okFn(store.peekDay(d))).length;

    return SubPage(
      title: title,
      actions: [
        if (habit != null)
          IconBtn(
            Icons.edit_outlined,
            color: c.label,
            onTap: () async {
              await editHabit(context, habit);
              if (context.mounted && !store.habits.any((e) => e.id == habitId))
                Navigator.of(context).pop();
            },
          ),
      ],
      children: [
        if (habit != null)
          Section(
            header: 'Qanday bajarish',
            children: [
              Padding(
                padding: const EdgeInsets.all(kPad),
                child: Text(
                  DayPlan.howFor(habit),
                  style: T.callout.copyWith(color: c.label, height: 1.4),
                ),
              ),
            ],
          ),
        Card0(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreakStats(
                current: store.streak(okFn),
                best: store.longestStreak(okFn),
                total: store.countDays(okFn),
              ),
              const SizedBox(height: 20),
              Heatmap(
                value: valueFn,
                targetCell: 15,
                onTapDay: (d) {
                  final v = valueFn(d);
                  showDayInfo(
                    context,
                    d,
                    v >= 1
                        ? 'bajarilgan'
                        : v > 0
                        ? '${(v * 100).round()}%'
                        : 'bajarilmagan',
                  );
                },
              ),
            ],
          ),
        ),
        Section(
          header: 'Oxirgi 30 kun',
          children: [
            Padding(
              padding: const EdgeInsets.all(kPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Bajarilgan kunlar',
                          style: T.body.copyWith(color: c.label),
                        ),
                      ),
                      Text(
                        '$rate30 / 30',
                        style: T.body.copyWith(color: c.secondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ProgressLine(value: rate30 / 30, height: 6),
                ],
              ),
            ),
          ],
        ),
        ?extra,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPad + 8),
          child: Text(
            'Streak uzilsa, tushkunlikka tushmang. Bir kun o\'tkazib yuborish mumkin, ikki kun ketma-ket mumkin emas.',
            textAlign: TextAlign.center,
            style: T.footnote.copyWith(color: c.secondary, height: 1.4),
          ),
        ),
      ],
    );
  }
}

/// Namozlar kesimida: oxirgi 30 kunda har bir namoz necha marta o'qilgan.
class _PrayerBreakdown extends StatelessWidget {
  const _PrayerBreakdown();
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final now = F.dayOnly(DateTime.now());
    final days = List.generate(
      30,
      (i) => DateTime(now.year, now.month, now.day - i),
    );
    return Section(
      header: 'Har bir namoz, 30 kun',
      children: Prayer.values.map((p) {
        final n = days
            .where((d) => store.peekDay(d)?.prayers.contains(p) ?? false)
            .length;
        return Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.label,
                      style: T.callout.copyWith(color: c.label),
                    ),
                  ),
                  Text(
                    '$n / 30',
                    style: T.callout.copyWith(color: c.secondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ProgressLine(value: n / 30),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ---------------- Toza kunlar ----------------

class _CleanCard extends StatelessWidget {
  const _CleanCard();
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final days = store.cleanDays;
    return Card0(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nafs bilan kurash',
            style: T.footnote.copyWith(color: c.secondary),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$days',
                style: T.number.copyWith(color: c.label, fontSize: 48),
              ),
              const SizedBox(width: 8),
              Text('kun toza', style: T.headline.copyWith(color: c.secondary)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Eng uzoq: ${store.bestCleanDays} kun  ·  ${store.resistedCount} marta yengdingiz',
            style: T.footnote.copyWith(color: c.secondary),
          ),
          const SizedBox(height: 16),
          ProgressLine(value: days / _goal(days), height: 6),
          const SizedBox(height: 6),
          Text(
            'Keyingi marra: ${_goal(days)} kun',
            style: T.caption.copyWith(
              color: c.secondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'SOS',
                  danger: true,
                  tonal: true,
                  onTap: () => openSos(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Tahlil',
                  tonal: true,
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute(builder: (_) => const TriggersScreen()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static int _goal(int d) {
    for (final g in const [3, 7, 14, 30, 40, 60, 90, 180, 365]) {
      if (d < g) return g;
    }
    return ((d ~/ 365) + 1) * 365;
  }
}

// ---------------- Haftalik jadval ----------------

class _WeekHeader extends StatelessWidget {
  const _WeekHeader({required this.week, required this.today});
  final List<DateTime> week;
  final DateTime today;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 4),
      child: Row(
        children: [
          const Spacer(),
          for (var i = 0; i < 7; i++)
            SizedBox(
              width: 22,
              child: Text(
                F.weekdaysShort[i],
                textAlign: TextAlign.center,
                style: T.caption.copyWith(
                  color: week[i] == today ? c.accent : c.secondary,
                  fontSize: 11,
                ),
              ),
            ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.title,
    required this.icon,
    required this.week,
    required this.today,
    required this.value,
    required this.streak,
    this.onTap,
  });
  final String title;
  final IconData icon;
  final List<DateTime> week;
  final DateTime today;
  final double Function(DateTime d) value;
  final int streak;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: c.secondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: T.callout.copyWith(color: c.label),
              ),
            ),
            for (final d in week)
              SizedBox(
                width: 22,
                child: Center(
                  child: _Dot(value: d.isAfter(today) ? -1 : value(d)),
                ),
              ),
            SizedBox(
              width: 40,
              child: Text(
                streak > 0 ? '$streak' : '–',
                textAlign: TextAlign.right,
                style: T.subhead.copyWith(
                  color: streak > 0 ? c.accent : c.tertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.value});
  final double value; // -1 = kelajak
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const s = 14.0;
    if (value < 0) {
      return Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c.fill, width: 1.5),
        ),
      );
    }
    if (value >= 1) {
      return Container(
        width: s,
        height: s,
        decoration: BoxDecoration(shape: BoxShape.circle, color: c.accent),
      );
    }
    if (value > 0) {
      return SizedBox(
        width: s,
        height: s,
        child: CircularProgressIndicator(
          value: value,
          strokeWidth: 3,
          backgroundColor: c.fill,
          color: c.accent,
        ),
      );
    }
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(shape: BoxShape.circle, color: c.fill),
    );
  }
}

// ---------------- Odatni tahrirlash ----------------

Future<void> editHabit(BuildContext context, Habit? h) {
  return showSheet(context, _HabitEditor(habit: h), full: true);
}

class _HabitEditor extends StatefulWidget {
  const _HabitEditor({this.habit});
  final Habit? habit;
  @override
  State<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<_HabitEditor> {
  late final _title = TextEditingController(text: widget.habit?.title ?? '')
    ..addListener(() => setState(() {}));
  late final _target = TextEditingController(
    text: '${widget.habit?.target ?? 33}',
  );
  late final _unit = TextEditingController(text: widget.habit?.unit ?? 'marta');
  late bool _counter = widget.habit?.isCounter ?? false;
  late String _icon = widget.habit?.icon ?? 'star';
  late HabitSlot _slot = widget.habit?.slot ?? HabitSlot.day;

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    _unit.dispose();
    super.dispose();
  }

  void _save() {
    final store = AppScope.read(context);
    final target = _counter
        ? (int.tryParse(_target.text.trim()) ?? 1).clamp(2, 100000)
        : 1;
    store.upsertHabit(
      Habit(
        id: widget.habit?.id ?? newId(),
        title: _title.text.trim(),
        target: target,
        unit: _counter
            ? _unit.text.trim()
            : (widget.habit?.isCounter == false ? widget.habit!.unit : ''),
        icon: _icon,
        slot: _slot,
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final store = AppScope.read(context);
    final ok = await confirmAction(
      context,
      title: '«${widget.habit!.title}» odatini o\'chirasizmi?',
      message: 'O\'tgan kunlardagi belgilar hisobga olinmay qoladi.',
      action: 'O\'chirish',
    );
    if (ok && mounted) {
      store.removeHabit(widget.habit!);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetBar(
          title: widget.habit == null ? 'Yangi odat' : 'Odat',
          onDone: _title.text.trim().isEmpty ? null : _save,
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.only(
              top: 8,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              Section(
                children: [
                  FieldCell(
                    controller: _title,
                    hint: 'Nomi, masalan: Ertalab yugurish',
                    autofocus: widget.habit == null,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad, 10),
                child: Text(
                  'Qachon',
                  style: T.sectionHeader.copyWith(color: c.secondary),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 20),
                child: Segmented<HabitSlot>(
                  items: {for (final s in HabitSlot.values) s: s.label},
                  value: _slot,
                  onChanged: (v) => setState(() => _slot = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 26),
                child: Segmented<bool>(
                  items: const {false: 'Belgilash', true: 'Sanoq bilan'},
                  value: _counter,
                  onChanged: (v) => setState(() => _counter = v),
                ),
              ),
              if (_counter)
                Section(
                  header: 'Kunlik maqsad',
                  footer: 'Masalan: 100 marta zikr yoki 5 sahifa Qur\'on.',
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FieldCell(
                            controller: _target,
                            hint: 'Son',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        Expanded(
                          child: FieldCell(
                            controller: _unit,
                            hint: 'Birlik: marta, sahifa',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad, 10),
                child: Text(
                  'Belgi',
                  style: T.sectionHeader.copyWith(color: c.secondary),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 26),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: Habit.icons.entries.map((e) {
                    final sel = e.key == _icon;
                    return Pressable(
                      onTap: () => setState(() => _icon = e.key),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: sel ? c.accent : c.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          e.value,
                          color: sel ? c.onAccent : c.label,
                          size: 22,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (widget.habit != null)
                Section(
                  children: [
                    Cell(
                      title: 'Odatni o\'chirish',
                      titleColor: c.danger,
                      onTap: _delete,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- Qo'zg'atuvchilar tahlili ----------------

class TriggersScreen extends StatelessWidget {
  const TriggersScreen({super.key});

  static String _part(DateTime t) {
    final h = t.hour;
    if (h >= 5 && h < 11) return 'Tong (05–11)';
    if (h >= 11 && h < 17) return 'Kun (11–17)';
    if (h >= 17 && h < 22) return 'Kech (17–22)';
    return 'Tun (22–05)';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final logs = store.urges.reversed.toList();
    final falls = logs.where((e) => !e.resisted).length;

    List<Widget> bars(Map<String, int> m) {
      if (m.isEmpty) return [const EmptyNote('Hali ma\'lumot yo\'q')];
      final max = m.values.reduce((a, b) => a > b ? a : b);
      final entries = m.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return entries
          .map(
            (e) => Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.key,
                          style: T.callout.copyWith(color: c.label),
                        ),
                      ),
                      Text(
                        '${e.value}',
                        style: T.callout.copyWith(color: c.secondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ProgressLine(value: e.value / max),
                ],
              ),
            ),
          )
          .toList();
    }

    Map<String, int> count(String Function(UrgeLog) key) {
      final m = <String, int>{};
      for (final l in logs) {
        final k = key(l);
        if (k.isNotEmpty) m[k] = (m[k] ?? 0) + 1;
      }
      return m;
    }

    return SubPage(
      title: 'Tahlil',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 4, kPad, 26),
          child: Row(
            children: [
              _MiniStat(value: '${logs.length}', label: 'Xohish'),
              const SizedBox(width: 10),
              _MiniStat(value: '${store.resistedCount}', label: 'Yengildi'),
              const SizedBox(width: 10),
              _MiniStat(value: '$falls', label: 'Yiqilish'),
            ],
          ),
        ),
        Section(
          header: 'Kunning qaysi vaqtida',
          children: bars(count((l) => _part(l.time))),
        ),
        Section(header: 'Qayerda', children: bars(count((l) => l.place))),
        Section(
          header: 'Qanday holatda',
          children: bars(count((l) => l.feeling)),
        ),
        Section(
          header: 'Himoya',
          children: [
            Cell(
              leading: const Glyph(Icons.shield_outlined),
              title: 'Telefonni himoyalash',
              subtitle: 'Filtr, uyqu rejimi va oddiy qoidalar',
              chevron: true,
              onTap: () => Navigator.of(
                context,
              ).push(CupertinoPageRoute(builder: (_) => const ProtectScreen())),
            ),
          ],
        ),
        if (logs.isNotEmpty)
          Section(
            header: 'Oxirgi yozuvlar',
            children: logs.take(30).map((l) {
              final parts = [
                l.place,
                l.feeling,
              ].where((e) => e.isNotEmpty).join(' · ');
              return Cell(
                leading: Icon(
                  l.resisted
                      ? Icons.check_circle_rounded
                      : Icons.replay_rounded,
                  color: l.resisted ? c.accent : c.secondary,
                  size: 22,
                ),
                title: '${F.relativeDay(l.time)}, ${F.time(l.time)}',
                subtitle: [parts, l.note]
                    .where((e) => e.isNotEmpty)
                    .join('\n')
                    .ifEmpty(l.resisted ? 'Yengildi' : 'Yiqilish'),
              );
            }).toList(),
          ),
      ],
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(kRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: T.title.copyWith(color: c.label)),
            const SizedBox(height: 2),
            Text(label, style: T.footnote.copyWith(color: c.secondary)),
          ],
        ),
      ),
    );
  }
}
