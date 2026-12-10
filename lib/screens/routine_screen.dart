import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/prayer.dart';
import 'alarm_section.dart';
import 'blocker_screen.dart';
import 'day_cards.dart';

Future<void> openRoutine(BuildContext context) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const RoutineScreen()));

/// Shaxsiy kun tartibi: turish, ish, uyga qaytish, yotish, namoz bosqichlari.
class RoutineScreen extends StatelessWidget {
  const RoutineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final s = store.settings;
    final c = context.c;

    void set(void Function(Settings s) f) => store.updateSettings((x) {
          f(x);
          x.routineSet = true;
        }, reschedule: true);

    Widget time(IconData icon, String title, int value, void Function(Settings s, int v) apply) => Cell(
          leading: Glyph(icon),
          title: title,
          value: hm(value),
          chevron: true,
          onTap: () async {
            final v = await pickTime(context, value);
            if (v != null) set((x) => apply(x, v));
          },
        );

    final stage = store.prayerStage;
    final names = Prayer.values.where(stage.contains).map((p) => p.label).join(', ');
    final today = PrayerService.forDate(store.city, DateTime.now());

    return SubPage(
      title: 'Kun tartibi',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 18),
          child: Text(
            'Kun rejasi shu vaqtlarga qarab o\'zi tuziladi. Istalgan vaqtda o\'zgartirishingiz mumkin.',
            style: T.callout.copyWith(color: c.secondary, height: 1.4),
          ),
        ),
        Section(
          header: 'Vaqtlar',
          dividerIndent: kPad + 38,
          children: [
            time(Icons.alarm_rounded, 'Turish (ish kuni)', s.wakeMin, (x, v) => x.wakeMin = v),
            time(Icons.wb_sunny_outlined, 'Turish (dam olish kuni)', s.restWakeMin, (x, v) => x.restWakeMin = v),
            time(Icons.work_outline_rounded, 'Ishga chiqish', s.leaveMin, (x, v) => x.leaveMin = v),
            time(Icons.home_outlined, 'Uyga qaytish', s.homeMin, (x, v) => x.homeMin = v),
            time(Icons.bedtime_outlined, 'Yotish (maqsad)', s.bedGoal, (x, v) => x.bedGoal = v),
          ],
        ),
        const AlarmSection(),
        Section(
          header: 'Ish kunlari',
          children: [
            Padding(
              padding: const EdgeInsets.all(kPad),
              child: Row(
                children: [
                  for (var i = 1; i <= 7; i++) ...[
                    Expanded(
                      child: _Day(
                        label: F.weekdaysShort[i - 1],
                        on: s.workDays.contains(i),
                        onTap: () => set((x) {
                          x.workDays = x.workDays.contains(i)
                              ? (x.workDays.where((e) => e != i).toList())
                              : ([...x.workDays, i]..sort());
                        }),
                      ),
                    ),
                    if (i < 7) const SizedBox(width: 4),
                  ],
                ],
              ),
            ),
          ],
        ),
        Section(
          header: 'Uyqu',
          footer: s.bedGradual
              ? 'Har hafta 15 daqiqa oldinga suriladi. Bu hafta yotish: ${hm(store.effectiveBed)}.'
              : 'Yotish vaqti darhol maqsadga o\'rnatilgan: ${hm(store.effectiveBed)}.',
          dividerIndent: kPad + 38,
          children: [
            Cell(
              leading: const Glyph(Icons.trending_down_rounded),
              title: 'Asta-sekin erta yotish',
              trailing: Switch(value: s.bedGradual, onChanged: (v) => set((x) => x.bedGradual = v)),
            ),
            if (s.bedGradual)
              time(Icons.nights_stay_outlined, 'Boshlang\'ich yotish vaqti', s.bedStart, (x, v) => x.bedStart = v),
          ],
        ),
        Section(
          header: 'Namoz',
          footer: s.prayerLadder
              ? 'Bu hafta rejada: $names. ${switch (store.routineWeek) {
                  0 => 'Keyingi hafta Shom qo\'shiladi.',
                  1 => 'Keyingi hafta Peshin va Asr qo\'shiladi.',
                  _ => 'Barcha 5 vaqt.',
                }}'
              : 'Barcha 5 vaqt rejada.',
          dividerIndent: kPad + 38,
          children: [
            Cell(
              leading: const Glyph(Icons.stairs_outlined),
              title: 'Bosqichma-bosqich boshlash',
              subtitle: '1-hafta 2 vaqt, 2-hafta 3 vaqt, keyin 5 vaqt',
              trailing: Switch(value: s.prayerLadder, onChanged: (v) => set((x) => x.prayerLadder = v)),
            ),
          ],
        ),
        Section(
          header: 'Namoz vaqtini tuzatish',
          footer: 'Vaqtlar O\'zbekiston musulmonlari idorasi jadvali (namozvaqti.uz) bo\'yicha hisoblanadi. '
              'Masjidingiz jadvali farq qilsa, ±30 daqiqagacha suring.',
          dividerIndent: kPad + 38,
          children: [
            for (final p in Prayer.values)
              Cell(
                leading: const Glyph(Icons.schedule_rounded),
                title: p.label,
                value: '${F.time(today.times[p]!)}'
                    '${(s.prayerAdj[p.name] ?? 0) == 0 ? '' : ' (${(s.prayerAdj[p.name]! > 0 ? '+' : '')}${s.prayerAdj[p.name]})'}',
                chevron: true,
                onTap: () async {
                  const opts = [-30, -20, -15, -10, -5, -3, -2, -1, 0, 1, 2, 3, 5, 10, 15, 20, 30];
                  final i = await showActions(
                    context,
                    title: '${p.label}: necha daqiqa?',
                    actions: opts.map((o) => (o == 0 ? 'Hisob bo\'yicha' : '${o > 0 ? '+' : ''}$o daqiqa', false)).toList(),
                  );
                  if (i != null) {
                    set((x) => x.prayerAdj = {...x.prayerAdj, p.name: opts[i]}..removeWhere((k, v) => v == 0));
                  }
                },
              ),
          ],
        ),
        Section(
          header: 'Juma g\'usli',
          footer: 'Hanafiy mazhabida juma g\'uslining sunnati juma kuni, bomdod kirgandan keyin qilinadi. '
              'Ishga chiqishdan oldin uyda qilish eng to\'g\'ri. Payshanba kechasi qilingan g\'usl poklik uchun yaxshi, lekin sunnat o\'rniga o\'tmasligi mumkin.',
          children: [
            Padding(
              padding: const EdgeInsets.all(kPad),
              child: Segmented<bool>(
                items: const {false: 'Juma ertalab', true: 'Payshanba kechqurun'},
                value: s.guslThursday,
                onChanged: (v) => set((x) => x.guslThursday = v),
              ),
            ),
          ],
        ),
        Section(
          children: [
            Cell(
              leading: const Glyph(Icons.block_rounded),
              title: 'Tungi bloklash va limitlar',
              chevron: true,
              onTap: () => openBlocker(context),
            ),
          ],
        ),
        if (!s.routineSet)
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 4, kPad, 0),
            child: PrimaryButton(
              label: 'Tayyor, boshlaymiz',
              onTap: () {
                store.updateSettings((x) {
                  x.routineSet = true;
                  x.routineSince = DateTime.now().millisecondsSinceEpoch;
                }, reschedule: true);
                Navigator.of(context).pop();
              },
            ),
          ),
        const SizedBox(height: 30),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: on ? c.accent : c.fill, borderRadius: BorderRadius.circular(10)),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: T.subhead.copyWith(color: on ? c.onAccent : c.label)),
        ),
      ),
    );
  }
}
