import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/prayer.dart';

String hm(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

String sleepText(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h soat' : '$h soat $m daqiqa';
}

Future<int?> pickTime(BuildContext context, int initial) async {
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: (initial ~/ 60) % 24, minute: initial % 60),
    builder: (ctx, child) => MediaQuery(
      data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  return t == null ? null : t.hour * 60 + t.minute;
}

/// Uyqu: kecha qachon yotdingiz, bugun qachon turdingiz.
class SleepSection extends StatelessWidget {
  const SleepSection({super.key, required this.date, required this.log});
  final DateTime date;
  final DayLog log;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final bed = log.extras[Extra.bed];
    final wake = log.extras[Extra.wake];
    final mins = Extra.sleepMinutes(log);
    String? note;
    if (mins != null) {
      note = mins < 6 * 60
          ? 'Kam uxladingiz. Bugun ertaroq yotishga harakat qiling.'
          : mins > 9 * 60
              ? 'Ko\'p uxladingiz. 7–8 soat yetarli.'
              : 'Yaxshi uyqu. Shu tartibni saqlang.';
    }
    return Section(
      header: 'Uyqu',
      headerTrailing: mins == null
          ? null
          : Text(sleepText(mins), style: T.sectionHeader.copyWith(color: c.accent)),
      footer: note ?? 'Bomdodga turish kechqurun erta yotishdan boshlanadi.',
      dividerIndent: kPad + 38,
      children: [
        Cell(
          leading: const Glyph(Icons.bedtime_outlined),
          title: 'Kecha yotdim',
          value: bed == null ? 'Belgilash' : hm(bed),
          onTap: () async {
            final v = await pickTime(context, bed ?? 23 * 60);
            if (v != null) store.setExtra(date, Extra.bed, v);
          },
        ),
        Cell(
          leading: const Glyph(Icons.wb_twilight_rounded),
          title: 'Bugun turdim',
          value: wake == null ? 'Belgilash' : hm(wake),
          onTap: () async {
            final now = DateTime.now();
            final v = await pickTime(context, wake ?? now.hour * 60 + now.minute);
            if (v != null) store.setExtra(date, Extra.wake, v);
          },
        ),
      ],
    );
  }
}

/// Dushanba va payshanba: nafl ro'za.
class FastingSection extends StatelessWidget {
  const FastingSection({super.key, required this.date, required this.log});
  final DateTime date;
  final DayLog log;

  static bool isSunnahDay(DateTime d) => d.weekday == DateTime.monday || d.weekday == DateTime.thursday;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final fasting = log.flag(Extra.fast);
    if (!isSunnahDay(date) && !fasting) return const SizedBox.shrink();
    final t = PrayerService.forDate(store.city, date);
    return Section(
      header: 'Ro\'za',
      footer: isSunnahDay(date)
          ? 'Dushanba va payshanba ro\'zasi sunnat. Nafsni jilovlashning eng kuchli yo\'li.'
          : null,
      children: [
        Cell(
          leading: Glyph(Icons.nightlight_outlined, color: fasting ? c.accent : c.secondary),
          title: fasting ? 'Ro\'zadorman' : 'Bugun ro\'za tutaman',
          subtitle: 'Saharlik ${F.time(t.times[Prayer.bomdod]!)} gacha · Iftor ${F.time(t.times[Prayer.shom]!)}',
          trailing: CheckDot(checked: fasting),
          onTap: () {
            tick();
            store.toggleExtra(date, Extra.fast);
          },
        ),
      ],
    );
  }
}

/// Juma amallari (payshanba kechqurun eslatma, juma kuni ro'yxat).
class JumaSection extends StatelessWidget {
  const JumaSection({super.key, required this.date, required this.log, required this.now});
  final DateTime date;
  final DayLog log;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    if (date.weekday == DateTime.thursday && now.hour >= 16) {
      return Section(
        header: 'Ertaga juma',
        children: [
          Cell(
            leading: const Glyph(Icons.mosque_outlined),
            title: 'Juma tayyorgarligi',
            subtitle: 'Kechqurun yoki ertalab g\'usl qiling, kiyimni tayyorlang, Kahf surasini o\'qishni rejalang.',
          ),
        ],
      );
    }
    if (date.weekday != DateTime.friday) return const SizedBox.shrink();
    final done = Extra.juma.where((e) => log.flag(e.$1)).length;
    return Section(
      header: 'Juma muborak',
      headerTrailing: Text('$done / ${Extra.juma.length}', style: T.sectionHeader.copyWith(
        color: done == Extra.juma.length ? c.accent : c.secondary,
      )),
      dividerIndent: kPad + 38,
      children: [
        for (final e in Extra.juma)
          Cell(
            leading: Glyph(e.$3, color: log.flag(e.$1) ? c.accent : c.secondary),
            title: e.$2,
            strike: log.flag(e.$1),
            trailing: CheckDot(checked: log.flag(e.$1)),
            onTap: () {
              tick();
              store.toggleExtra(date, e.$1);
            },
          ),
      ],
    );
  }
}
