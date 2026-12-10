import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'day_cards.dart';

Future<void> openWeekly(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WeeklyScreen()));

/// Bir haftalik ko'rsatkichlar.
class _Week {
  _Week(this.store, this.monday) : days = List.generate(7, (i) => DateTime(monday.year, monday.month, monday.day + i));

  final AppStore store;
  final DateTime monday;
  final List<DateTime> days;

  List<DateTime> get past {
    final today = F.dayOnly(DateTime.now());
    return days.where((d) => !d.isAfter(today)).toList();
  }

  int get prayers => days.fold(0, (a, d) => a + (store.peekDay(d)?.prayers.length ?? 0));

  double get habitRate {
    final p = past;
    if (p.isEmpty || store.habits.isEmpty) return 0;
    var done = 0;
    for (final d in p) {
      done += store.habits.where((h) => store.habitDone(store.peekDay(d), h)).length;
    }
    return done / (p.length * store.habits.length);
  }

  int get activeDays => days.where(store.activeDay).length;
  int get workouts => days.fold(0, (a, d) => a + store.workoutsOn(d).length);
  int get workoutMin => days.fold(0, (a, d) => a + store.workoutsOn(d).fold<int>(0, (x, w) => x + w.seconds)) ~/ 60;
  int get fasts => days.where((d) => store.peekDay(d)?.flag(Extra.fast) ?? false).length;

  int? get avgSleep {
    final v = days.map((d) => Extra.sleepMinutes(store.peekDay(d))).whereType<int>().toList();
    return v.isEmpty ? null : v.reduce((a, b) => a + b) ~/ v.length;
  }

  int? get avgSocial {
    final v = days.map((d) => store.peekDay(d)?.extras[Extra.social]).whereType<int>().toList();
    return v.isEmpty ? null : v.reduce((a, b) => a + b) ~/ v.length;
  }

  bool _inWeek(DateTime t) => !t.isBefore(monday) && t.isBefore(monday.add(const Duration(days: 7)));
  int get resisted => store.urges.where((u) => u.resisted && _inWeek(u.time)).length;
  int get falls => store.urges.where((u) => !u.resisted && _inWeek(u.time)).length;
  int get spent => store.txns.where((t) => !t.income && _inWeek(t.date)).fold(0, (a, t) => a + t.amount);
}

class WeeklyScreen extends StatefulWidget {
  const WeeklyScreen({super.key});
  @override
  State<WeeklyScreen> createState() => _WeeklyScreenState();
}

class _WeeklyScreenState extends State<WeeklyScreen> {
  late DateTime _monday = F.parseKey(AppStore.weekKey(DateTime.now()));

  bool get _isCurrent => AppStore.weekKey(DateTime.now()) == F.key(_monday);

  void _shift(int w) => setState(() => _monday = DateTime(_monday.year, _monday.month, _monday.day + 7 * w));

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final w = _Week(store, _monday);
    final prev = _Week(store, DateTime(_monday.year, _monday.month, _monday.day - 7));
    final sunday = w.days.last;
    final goal = store.weekGoals[F.key(_monday)];
    final best = w.past.isEmpty
        ? null
        : w.past.reduce((a, b) => store.dayScore(a) >= store.dayScore(b) ? a : b);

    Widget delta(num now, num before, {bool lowerIsBetter = false}) {
      if (before == 0 && now == 0) return const SizedBox.shrink();
      final diff = now - before;
      if (diff == 0) return Text('=', style: T.footnote.copyWith(color: c.secondary));
      final good = lowerIsBetter ? diff < 0 : diff > 0;
      return Text(
        '${diff > 0 ? '▲' : '▼'} ${diff.abs() is double ? (diff.abs() * 100).round() : diff.abs()}${diff.abs() is double ? '%' : ''}',
        style: T.footnote.copyWith(color: good ? c.accent : c.danger, fontWeight: FontWeight.w600),
      );
    }

    Widget row(IconData icon, String title, String value, Widget d) => Cell(
          leading: Glyph(icon),
          title: title,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(value, style: T.body.copyWith(color: c.label, fontWeight: FontWeight.w500)),
            const SizedBox(width: 8),
            SizedBox(width: 52, child: Align(alignment: Alignment.centerRight, child: d)),
          ]),
        );

    return SubPage(
      title: 'Haftalik tahlil',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 14),
          child: Row(
            children: [
              IconBtn(Icons.chevron_left_rounded, onTap: () => _shift(-1), color: c.accent),
              Expanded(
                child: Text(
                  '${F.shortDate(_monday)} – ${F.shortDate(sunday)}',
                  textAlign: TextAlign.center,
                  style: T.headline.copyWith(color: c.label),
                ),
              ),
              IconBtn(Icons.chevron_right_rounded, onTap: _isCurrent ? null : () => _shift(1),
                  color: _isCurrent ? c.tertiary : c.accent),
            ],
          ),
        ),
        Card0(
          child: SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: w.days.map((d) {
                final v = store.dayScore(d);
                final future = d.isAfter(F.dayOnly(DateTime.now()));
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(future ? '' : '${(v * 100).round()}', style: T.caption.copyWith(color: c.secondary, fontSize: 11)),
                      const SizedBox(height: 4),
                      Container(
                        width: 22,
                        height: future ? 4 : 4 + 74 * v,
                        decoration: BoxDecoration(
                          color: future ? c.fill : (v >= 0.5 ? c.accent : c.accent.withValues(alpha: 0.35)),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(F.weekdaysShort[d.weekday - 1], style: T.caption.copyWith(color: c.secondary)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Section(
          header: 'Natijalar',
          footer: 'Strelka o\'tgan haftaga nisbatan o\'zgarishni ko\'rsatadi.',
          dividerIndent: kPad + 38,
          children: [
            row(Icons.schedule_rounded, 'Namozlar', '${w.prayers} / 35', delta(w.prayers, prev.prayers)),
            row(Icons.check_circle_outline_rounded, 'Odatlar', '${(w.habitRate * 100).round()}%', delta(w.habitRate, prev.habitRate)),
            row(Icons.local_fire_department_outlined, 'Faol kunlar', '${w.activeDays} / 7', delta(w.activeDays, prev.activeDays)),
            row(Icons.timer_outlined, 'Mashqlar', '${w.workouts} · ${w.workoutMin} daq', delta(w.workoutMin, prev.workoutMin)),
            row(Icons.bedtime_outlined, 'O\'rtacha uyqu', w.avgSleep == null ? '—' : hm(w.avgSleep!), const SizedBox.shrink()),
            row(Icons.nightlight_outlined, 'Ro\'za', '${w.fasts} kun', delta(w.fasts, prev.fasts)),
            row(Icons.phonelink_off_rounded, 'Ijtimoiy tarmoq', w.avgSocial == null ? '—' : '${w.avgSocial} daq/kun',
                delta(w.avgSocial ?? 0, prev.avgSocial ?? 0, lowerIsBetter: true)),
            row(Icons.shield_outlined, 'Nafs: yengildi', '${w.resisted}', delta(w.resisted, prev.resisted)),
            row(Icons.replay_rounded, 'Nafs: yiqilish', '${w.falls}', delta(w.falls, prev.falls, lowerIsBetter: true)),
            row(Icons.account_balance_wallet_outlined, 'Chiqim', F.money(w.spent), delta(w.spent, prev.spent, lowerIsBetter: true)),
          ],
        ),
        if (best != null && store.dayScore(best) > 0)
          Section(
            header: 'Eng yaxshi kun',
            children: [
              Cell(
                leading: const Glyph(Icons.star_outline_rounded),
                title: '${F.weekdays[best.weekday - 1]}, ${F.shortDate(best)}',
                value: '${(store.dayScore(best) * 100).round()}%',
              ),
            ],
          ),
        Section(
          header: 'Hafta maqsadi',
          footer: _isCurrent
              ? 'Bitta aniq maqsad. Masalan: «Har kuni bomdodga turaman».'
              : null,
          children: [
            Cell(
              leading: const Glyph(Icons.flag_outlined),
              title: goal ?? (_isCurrent ? 'Maqsad qo\'yish' : 'Maqsad qo\'yilmagan'),
              titleColor: goal == null ? (_isCurrent ? c.accent : c.secondary) : null,
              chevron: _isCurrent,
              onTap: !_isCurrent
                  ? null
                  : () async {
                      final v = await askText(context, title: 'Hafta maqsadi', initial: goal ?? '', hint: 'Bitta aniq maqsad');
                      if (v != null) store.setWeekGoal(_monday, v);
                    },
            ),
          ],
        ),
      ],
    );
  }
}
