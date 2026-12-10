import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/plan.dart';
import '../data/store.dart';
import 'day_cards.dart';
import 'routine_screen.dart';

Future<void> openPlanEditor(BuildContext context) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const PlanEditorScreen()));

/// Qadam vaqtini o'zgartirish (namozdan tashqari).
Future<void> editStepTime(BuildContext context, PlanStep s) async {
  final store = AppScope.read(context);
  final m = await pickTime(context, s.time.hour * 60 + s.time.minute);
  if (m == null) return;
  if (s.custom) {
    final c = store.customSteps.where((e) => 'c_${e.id}' == s.id);
    if (c.isNotEmpty) {
      c.first.minute = m;
      store.upsertCustomStep(c.first);
    }
  } else {
    store.setPlanTime(s.id, m);
  }
}

/// Kun rejasini o'ziga moslash: yashirish, vaqt, o'z qadamlarini qo'shish.
class PlanEditorScreen extends StatelessWidget {
  const PlanEditorScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final store = AppScope.read(context);
    final title = await askText(context, title: 'Yangi qadam', hint: 'Masalan: Dadam bilan gaplashish');
    if (title == null || title.trim().isEmpty || !context.mounted) return;
    final now = DateTime.now();
    final m = await pickTime(context, now.hour * 60 + (now.minute ~/ 5) * 5);
    if (m == null) return;
    store.upsertCustomStep(CustomStep(id: newId(), title: title.trim(), minute: m));
  }

  Future<void> _stepMenu(BuildContext context, PlanStep s) async {
    final store = AppScope.read(context);
    final hasTime = store.planTimes.containsKey(s.id);
    final actions = <(String, bool)>[
      ('Vaqtini o\'zgartirish', false),
      if (hasTime) ('Asl vaqtga qaytarish', false),
      if (s.custom) ('Nomini o\'zgartirish', false),
      if (s.custom) ('O\'chirish', true),
    ];
    final i = await showActions(context, title: s.title, actions: actions);
    if (i == null || !context.mounted) return;
    final label = actions[i].$1;
    if (label.startsWith('Vaqtini')) {
      await editStepTime(context, s);
    } else if (label.startsWith('Asl')) {
      store.setPlanTime(s.id, null);
    } else if (label.startsWith('Nomini')) {
      final c = store.customSteps.firstWhere((e) => 'c_${e.id}' == s.id);
      final v = await askText(context, title: 'Qadam nomi', initial: c.title);
      if (v != null && v.trim().isNotEmpty) {
        c.title = v.trim();
        store.upsertCustomStep(c);
      }
    } else {
      final c = store.customSteps.firstWhere((e) => 'c_${e.id}' == s.id);
      final ok = await confirmAction(context, title: '«${c.title}» o\'chirilsinmi?', action: 'O\'chirish');
      if (ok) store.removeCustomStep(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final now = DateTime.now();
    final steps = DayPlan.catalog(store, now);
    final easy = DayPlan.easyHide(store, now);
    final isEasy = store.planHidden.length == easy.length && store.planHidden.containsAll(easy) && easy.isNotEmpty;
    final isFull = store.planHidden.isEmpty;

    return SubPage(
      title: 'Rejani sozlash',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 14),
          child: Text(
            'Hammasini birdan qilish shart emas. Boshlash uchun «Yengil» rejimni tanlang, keyin asta-sekin qadam qo\'shing.',
            style: T.callout.copyWith(color: c.secondary, height: 1.4),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 20),
          child: Row(children: [
            Expanded(child: Pill(label: 'Yengil', selected: isEasy, onTap: () => store.hideMany(easy))),
            const SizedBox(width: 10),
            Expanded(child: Pill(label: 'To\'liq', selected: isFull, onTap: () => store.hideMany(const []))),
          ]),
        ),
        Section(
          children: [
            Cell(
              leading: const Glyph(Icons.schedule_rounded),
              title: 'Kun tartibi',
              subtitle: 'Turish, ish, yotish vaqtlari va namoz bosqichi',
              chevron: true,
              onTap: () => openRoutine(context),
            ),
          ],
        ),
        Section(
          header: 'Qadamlar',
          footer: 'Namoz vaqtlari o\'zgarmaydi. Boshqa qadamni o\'chirib-yoqish, vaqtini o\'zgartirish uchun uni bosing.',
          dividerIndent: kPad + 38,
          children: [
            for (final s in steps)
              Cell(
                leading: Glyph(s.icon, color: s.fixed || !store.planHidden.contains(s.id) ? c.label : c.tertiary),
                title: s.title,
                subtitle: s.fixed
                    ? 'Vaqti qat\'iy'
                    : store.planTimes.containsKey(s.id) || s.custom
                        ? '${F.time(s.time)} · o\'zingiz belgilagan'
                        : F.time(s.time),
                trailing: s.fixed
                    ? Icon(Icons.lock_outline_rounded, size: 18, color: c.tertiary)
                    : Switch(
                        value: !store.planHidden.contains(s.id),
                        onChanged: (v) => store.setPlanHidden(s.id, !v),
                      ),
                onTap: s.fixed ? null : () => _stepMenu(context, s),
              ),
            Cell(
              leading: Icon(Icons.add_circle_rounded, color: c.accent, size: 24),
              title: 'O\'z qadamimni qo\'shish',
              titleColor: c.accent,
              onTap: () => _add(context),
            ),
          ],
        ),
        Section(
          children: [
            Cell(
              title: 'Rejani asl holatiga qaytarish',
              titleColor: c.danger,
              onTap: () async {
                final ok = await confirmAction(
                  context,
                  title: 'Reja asl holatiga qaytarilsinmi?',
                  message: 'Yashirilgan qadamlar qaytadi, o\'zgargan vaqtlar va qo\'shgan qadamlaringiz o\'chadi.',
                  action: 'Qaytarish',
                );
                if (ok) store.resetPlan();
              },
            ),
          ],
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}
