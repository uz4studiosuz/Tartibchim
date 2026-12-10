import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/backup.dart';
import '../services/notify.dart';
import '../services/prayer.dart';
import 'blocker_screen.dart';
import 'onboarding.dart';
import 'protect.dart';
import 'alarm_section.dart';
import 'reflection.dart';
import 'routine_screen.dart';
import 'weekly.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final s = store.settings;
    final c = context.c;
    final today = F.dayOnly(DateTime.now());
    final last7 = List.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );

    final prayers = last7.fold<int>(
      0,
      (a, d) => a + (store.peekDay(d)?.prayers.length ?? 0),
    );
    final reflections =
        store.days.entries.where((e) => e.value.reflection != null).toList()
          ..sort((a, b) => b.key.compareTo(a.key));

    return AppPage(
      title: s.name.isEmpty ? 'Men' : s.name,
      children: [
        Section(
          header: 'Oxirgi 7 kun',
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 14),
              child: _ScoreChart(days: last7),
            ),
            Cell(
              leading: const Glyph(Icons.schedule_rounded),
              title: 'Namozlar',
              value: '$prayers / 35',
            ),
            for (final h in store.habits)
              Cell(
                leading: Glyph(h.iconData),
                title: h.title,
                value:
                    '${last7.where((d) => store.habitDone(store.peekDay(d), h)).length} / 7 kun',
              ),
            Cell(
              leading: const Glyph(Icons.shield_outlined),
              title: 'Toza kunlar',
              value: '${store.cleanDays}',
            ),
          ],
          dividerIndent: kPad + 38,
        ),
        Section(
          children: [
            Cell(
              leading: const Glyph(Icons.schedule_rounded),
              title: 'Kun tartibi',
              subtitle: 'Turish, ish, uyga qaytish, yotish, namoz bosqichi',
              chevron: true,
              onTap: () => openRoutine(context),
            ),
            Cell(
              leading: const Glyph(Icons.insights_rounded),
              title: 'Haftalik tahlil',
              subtitle: 'O\'tgan hafta bilan solishtirish va hafta maqsadi',
              chevron: true,
              onTap: () => openWeekly(context),
            ),
          ],
          dividerIndent: kPad + 38,
        ),
        Section(
          header: 'Kundalik',
          dividerIndent: kPad + 38,
          children: reflections.isEmpty
              ? [const EmptyNote('Kechki hisoblar shu yerda to\'planadi.')]
              : reflections.take(14).map((e) {
                  final d = F.parseKey(e.key);
                  final r = e.value.reflection!;
                  final preview = [
                    r.good,
                    r.thanks,
                    r.improve,
                  ].firstWhere((x) => x.isNotEmpty, orElse: () => '');
                  return Cell(
                    leading: const Glyph(Icons.menu_book_outlined),
                    title: F.relativeDay(d),
                    subtitle: [
                      if (r.mood > 0)
                        'Kayfiyat: ${Reflection.moods[r.mood - 1]}',
                      if (preview.isNotEmpty) preview,
                    ].join(' · '),
                    chevron: true,
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => ReflectionScreen(date: d),
                      ),
                    ),
                  );
                }).toList(),
        ),
        Section(
          header: 'Namoz vaqtlari',
          footer:
              'Hanafiy mazhabi, bomdod va xufton 15°. Mahalliy masjid jadvalidan 1–3 daqiqa farq qilishi mumkin.',
          dividerIndent: kPad + 38,
          children: [
            Cell(
              leading: const Glyph(Icons.place_outlined),
              title: 'Shahar',
              value: store.city.name,
              chevron: true,
              onTap: () async {
                final r = await pickCity(context, s.cityId);
                if (r != null)
                  store.updateSettings((s) => s.cityId = r, reschedule: true);
              },
            ),
            Cell(
              leading: const Glyph(Icons.calendar_today_outlined),
              title: 'Bugungi jadval',
              chevron: true,
              onTap: () => Navigator.of(
                context,
              ).push(CupertinoPageRoute(builder: (_) => const _TimesScreen())),
            ),
          ],
        ),
        Section(
          header: 'Eslatmalar',
          dividerIndent: kPad + 38,
          children: [
            _Toggle(
              icon: Icons.notifications_none_rounded,
              title: 'Namoz vaqti kirganda',
              value: s.notifyPrayers,
              onChanged: (v) => store.updateSettings(
                (s) => s.notifyPrayers = v,
                reschedule: true,
              ),
            ),
            _Toggle(
              icon: Icons.checklist_rounded,
              title: 'Kun rejasi qadamlari',
              subtitle: 'Har qadam boshida, keyingisigacha qolgan vaqt bilan',
              value: s.notifyPlan,
              onChanged: (v) => store.updateSettings((s) => s.notifyPlan = v, reschedule: true),
            ),
            if (!s.notifyPlan) ...[
            _Toggle(
              icon: Icons.wb_twilight_rounded,
              title: 'Ertalabki reja',
              subtitle: '07:30',
              value: s.notifyMorning,
              onChanged: (v) => store.updateSettings(
                (s) => s.notifyMorning = v,
                reschedule: true,
              ),
            ),
            _Toggle(
              icon: Icons.bedtime_outlined,
              title: 'Kechki hisob',
              subtitle: '21:30',
              value: s.notifyEvening,
              onChanged: (v) => store.updateSettings(
                (s) => s.notifyEvening = v,
                reschedule: true,
              ),
            ),
            _Toggle(
              icon: Icons.bed_outlined,
              title: 'Telefonni chetga qo\'yish',
              subtitle: '22:45',
              value: s.notifyNight,
              onChanged: (v) => store.updateSettings(
                (s) => s.notifyNight = v,
                reschedule: true,
              ),
            ),
            ],
            _Toggle(
              icon: Icons.insights_rounded,
              title: 'Hafta yakuni',
              subtitle: 'Yakshanba 20:00',
              value: s.notifyWeekly,
              onChanged: (v) => store.updateSettings((s) => s.notifyWeekly = v, reschedule: true),
            ),
            _Toggle(
              icon: Icons.mosque_outlined,
              title: 'Juma tayyorgarligi',
              subtitle: 'Payshanba 20:00, juma 10:00',
              value: s.notifyJuma,
              onChanged: (v) => store.updateSettings((s) => s.notifyJuma = v, reschedule: true),
            ),
            _Toggle(
              icon: Icons.nightlight_outlined,
              title: 'Ro\'za niyati',
              subtitle: 'Yakshanba va chorshanba 21:00',
              value: s.notifyFast,
              onChanged: (v) => store.updateSettings((s) => s.notifyFast = v, reschedule: true),
            ),
            Cell(
              leading: const Glyph(Icons.notifications_active_outlined),
              title: 'Sinov eslatmasi',
              subtitle: 'Hozir bittasi va 1 daqiqadan keyin yana bittasi keladi',
              onTap: () async {
                final ok = await Notify.test();
                if (context.mounted) {
                  toast(context, ok ? 'Yuborildi. Telefon ekranini tekshiring' : "Eslatmalarga ruxsat yo'q");
                }
              },
            ),
            Cell(
              leading: const Glyph(Icons.verified_user_outlined),
              title: 'Ruxsatni tekshirish',
              onTap: () async {
                final ok = await Notify.requestPermission();
                if (context.mounted) {
                  toast(
                    context,
                    ok
                        ? 'Eslatmalarga ruxsat bor'
                        : 'Ruxsatni telefon sozlamalaridan yoqing',
                  );
                }
              },
            ),
          ],
        ),
        Section(
          header: 'Ko\'rinish',
          children: [
            Padding(
              padding: const EdgeInsets.all(kPad),
              child: Segmented<ThemeMode>(
                items: const {
                  ThemeMode.system: 'Tizim',
                  ThemeMode.light: 'Yorug\'',
                  ThemeMode.dark: 'Qorong\'i',
                },
                value: s.theme,
                onChanged: (v) => store.updateSettings((s) => s.theme = v),
              ),
            ),
          ],
        ),
        Section(
          dividerIndent: kPad + 38,
          children: [
            Cell(
              leading: const Glyph(Icons.person_outline_rounded),
              title: 'Ism',
              value: s.name.isEmpty ? 'Kiritilmagan' : s.name,
              chevron: true,
              onTap: () async {
                final v = await askText(
                  context,
                  title: 'Ismingiz',
                  initial: s.name,
                );
                if (v != null) store.updateSettings((s) => s.name = v);
              },
            ),
            Cell(
              leading: const Glyph(Icons.alarm_on_rounded),
              title: 'Budilnik',
              subtitle: "O'tirib-turib o'chadi · sinab ko'rish",
              chevron: true,
              onTap: () => openAlarm(context),
            ),
            Cell(
              leading: const Glyph(Icons.block_rounded),
              title: 'Ilovalarni bloklash',
              subtitle: 'Instagram, YouTube, Telegram, brauzer...',
              chevron: true,
              onTap: () => openBlocker(context),
            ),
            Cell(
              leading: const Glyph(Icons.security_rounded),
              title: 'Telefonni himoyalash',
              chevron: true,
              onTap: () => Navigator.of(
                context,
              ).push(CupertinoPageRoute(builder: (_) => const ProtectScreen())),
            ),
            Cell(
              leading: const Glyph(Icons.phonelink_off_rounded),
              title: 'Ijtimoiy tarmoq maqsadi',
              subtitle: 'Faqat kechki hisobda ogohlantiradi, bloklamaydi',
              value: '${s.socialLimit} daqiqa',
              chevron: true,
              onTap: () async {
                final opts = [30, 45, 60, 90, 120];
                final i = await showActions(
                  context,
                  title: 'Kunlik limit',
                  actions: opts.map((m) => ('$m daqiqa', false)).toList(),
                );
                if (i != null) store.updateSettings((s) => s.socialLimit = opts[i]);
              },
            ),
          ],
        ),
        Section(
          header: 'Zaxira',
          footer: 'Zaxira faylini Telegram «Saqlangan xabarlar» yoki Google Drive\'ga yuboring. '
              'Telefon almashganda shu fayldan tiklaysiz.',
          dividerIndent: kPad + 38,
          children: [
            Cell(
              leading: const Glyph(Icons.ios_share_rounded),
              title: 'Zaxira nusxa yaratish',
              onTap: () => Backup.export(store),
            ),
            Cell(
              leading: const Glyph(Icons.restore_rounded),
              title: 'Zaxiradan tiklash',
              onTap: () async {
                final ok = await confirmAction(
                  context,
                  title: 'Zaxiradan tiklansinmi?',
                  message: 'Hozirgi ma\'lumotlar tanlangan fayldagi ma\'lumotlar bilan almashtiriladi.',
                  action: 'Faylni tanlash',
                  danger: false,
                );
                if (!ok) return;
                try {
                  final done = await Backup.import(store);
                  if (done && context.mounted) toast(context, 'Ma\'lumotlar tiklandi');
                } catch (e) {
                  if (context.mounted) toast(context, 'Tiklab bo\'lmadi: fayl mos emas');
                }
              },
            ),
          ],
        ),
        Section(
          footer:
              'Barcha ma\'lumotlar faqat shu telefonda saqlanadi. Ilovani o\'chirsangiz, ular ham o\'chadi.',
          children: [
            Cell(
              title: 'Barcha ma\'lumotlarni o\'chirish',
              titleColor: c.danger,
              onTap: () async {
                final ok = await confirmAction(
                  context,
                  title: 'Hamma narsa o\'chiriladi',
                  message:
                      'Namozlar, odatlar, pul yozuvlari va kundalik butunlay o\'chadi. Buni qaytarib bo\'lmaydi.',
                  action: 'Hammasini o\'chirish',
                );
                if (ok) await store.resetAll();
              },
            ),
          ],
        ),
        Center(
          child: Text(
            'Tartibchim 1.0',
            style: T.footnote.copyWith(color: c.tertiary),
          ),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    return Cell(
      leading: Glyph(icon),
      title: title,
      subtitle: subtitle,
      trailing: Switch(
        value: value,
        onChanged: (v) {
          tick();
          onChanged(v);
        },
      ),
    );
  }
}

/// 7 kunlik natija: tekis ustunlar, gradient yo'q.
class _ScoreChart extends StatelessWidget {
  const _ScoreChart({required this.days});
  final List<DateTime> days;
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final today = F.dayOnly(DateTime.now());
    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((d) {
          final v = store.dayScore(d);
          final isToday = d == today;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '${(v * 100).round()}',
                  style: T.caption.copyWith(color: c.secondary, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 22,
                  height: 4 + 82 * v,
                  decoration: BoxDecoration(
                    color: isToday
                        ? c.accent
                        : c.accent.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  F.weekdaysShort[d.weekday - 1],
                  style: T.caption.copyWith(
                    color: isToday ? c.accent : c.secondary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TimesScreen extends StatelessWidget {
  const _TimesScreen();
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final now = DateTime.now();
    final t = PrayerService.forDate(store.city, now);
    final cur = PrayerService.current(store.city, now);
    final c = context.c;
    String fmt(DateTime d) => F.time(d);
    return SubPage(
      title: store.city.name,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad + 4, 4, kPad, 16),
          child: Text(
            F.longDate(now),
            style: T.subhead.copyWith(color: c.secondary),
          ),
        ),
        Section(
          children: [
            Cell(
              title: 'Bomdod',
              value: fmt(t.times[Prayer.bomdod]!),
              titleColor: cur == Prayer.bomdod ? c.accent : null,
            ),
            Cell(
              title: 'Quyosh chiqishi',
              value: fmt(t.sunrise),
              titleColor: c.secondary,
            ),
            for (final p in Prayer.values.skip(1))
              Cell(
                title: p.label,
                value: fmt(t.times[p]!),
                titleColor: cur == p ? c.accent : null,
              ),
          ],
        ),
      ],
    );
  }
}
