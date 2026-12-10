import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/plan.dart';
import '../data/store.dart';
import 'counter.dart';
import 'plan_editor.dart';
import 'reflection.dart';
import 'routine_screen.dart';
import 'weekly.dart';
import 'workout.dart';

/// "1 soat 12 daqiqa" ko'rinishida qolgan vaqt.
String leftText(Duration d) {
  if (d.inMinutes < 1) return '1 daqiqadan kam';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h == 0) return '$m daqiqa';
  if (m == 0) return '$h soat';
  return '$h soat $m daqiqa';
}

/// Qadamning asosiy amali: belgilash, sanash, mashqni boshlash...
Future<void> runStep(BuildContext context, PlanStep s, DateTime date) async {
  final store = AppScope.read(context);
  tick();
  if (s.skipped) {
    // O'tkazilgan qadamni qaytarish.
    store.setExtra(date, 'skip_${s.id}', null);
    return;
  }
  switch (s.kind) {
    case StepKind.prayer:
      if (s.done) {
        store.togglePrayer(date, s.prayer!);
      } else {
        final late = s.until != null && s.until!.isBefore(DateTime.now());
        store.markPrayer(date, s.prayer!, qaza: late);
        if (late && context.mounted) toast(context, '${s.prayer!.label} qazo deb belgilandi. Alloh qabul qilsin!');
      }
    case StepKind.habit:
      final h = s.habit!;
      if (h.target > 1 && !s.done) {
        await openCounter(context, h, date);
      } else {
        store.setHabitCount(date, h, s.done ? 0 : h.target);
      }
    case StepKind.workout:
      if (s.done) return;
      await Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => WorkoutPlayer(workout: s.workout!),
      ));
    case StepKind.walk:
      store.toggleExtra(date, 'walk');
    case StepKind.planTasks:
      for (var i = store.day(date).tasks.length; i < 3; i++) {
        if (!context.mounted) return;
        final v = await askText(context, title: '${i + 1}-muhim ish', hint: 'Masalan: hisobotni tugatish');
        if (v == null || v.trim().isEmpty) break;
        store.addTask(date, v.trim());
      }
    case StepKind.task:
      store.toggleTask(date, s.task!);
    case StepKind.reflection:
      await Navigator.of(context).push(CupertinoPageRoute(builder: (_) => ReflectionScreen(date: date)));
    case StepKind.weekly:
      await openWeekly(context);
    case StepKind.extra:
      final day = date.add(Duration(days: s.dayOffset));
      store.toggleExtra(day, s.extraKey!);
      // Turish va uxlash vaqtlari uyqu kuzatuviga o'zi yoziladi.
      final now = DateTime.now();
      final nowMin = now.hour * 60 + now.minute;
      if (!s.done && s.id == 'up' && store.day(date).extras[Extra.wake] == null) {
        store.setExtra(date, Extra.wake, nowMin);
      }
      if (!s.done && s.id == 'sleep') {
        store.setExtra(date.add(const Duration(days: 1)), Extra.bed, nowMin);
      }
  }
}

/// Bugunga o'tkazib yuborish (namozdan tashqari).
void skipStep(BuildContext context, PlanStep s, DateTime date) {
  tick();
  AppScope.read(context).setExtra(date, 'skip_${s.id}', 1);
}

Future<void> openPlan(BuildContext context) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const PlanScreen()));

/// Missed prayers: mark one as made up (qazo).
Future<void> markQazaFromList(BuildContext context, List<PlanStep> missed, DateTime date) async {
  final store = AppScope.read(context);
  if (missed.length == 1) {
    store.markPrayer(date, missed.first.prayer!, qaza: true);
    toast(context, '${missed.first.prayer!.label} qazo deb belgilandi. Alloh qabul qilsin!');
    return;
  }
  final i = await showActions(
    context,
    title: 'Qaysi namozni qazo qilib o\'qidingiz?',
    actions: missed.map((s) => (s.prayer!.label, false)).toList(),
  );
  if (i == null) return;
  store.markPrayer(date, missed[i].prayer!, qaza: true);
}

/// Home screen: the day plan as steps. The current step is open, with the steps before and after it.
class NowCard extends StatefulWidget {
  const NowCard({super.key, required this.now});
  final DateTime now;
  @override
  State<NowCard> createState() => _NowCardState();
}

class _NowCardState extends State<NowCard> {
  bool _all = false;
  String? _open;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final now = widget.now;
    final date = F.dayOnly(now);
    final plan = DayPlan.build(store, date, now: now);
    final s = plan.current;
    final open = plan.openFixed;
    final missed = plan.missedPrayers;
    final steps = plan.steps;

    // Window: 2 before the current step, 4 after.
    var ci = s == null ? steps.length - 1 : steps.indexOf(s);
    if (ci < 0) ci = 0;
    final from = _all ? 0 : (ci - 2).clamp(0, steps.length);
    final to = _all ? steps.length : (ci + 5).clamp(0, steps.length);
    final shown = steps.sublist(from, to);

    String? timing;
    if (s != null) {
      if (s.time.isAfter(now)) {
        timing = 'Boshlanishiga ${leftText(s.time.difference(now))}';
      } else if (s.fixed && s.until != null && s.until!.isAfter(now)) {
        timing = 'Vaqt tugashiga ${leftText(s.until!.difference(now))}';
      }
    }

    Widget notice(IconData icon, Color color, String text, String action, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: T.subhead.copyWith(color: c.label))),
              Pill(label: action, onTap: onTap),
            ]),
          ),
        );

    return Card0(
      padding: const EdgeInsets.fromLTRB(kPad, 14, kPad, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(
              s == null ? 'KUN YAKUNLANDI' : (s.time.isAfter(now) ? 'KEYINGI · ${F.time(s.time)}' : 'HOZIR'),
              style: T.caption.copyWith(color: c.accent, letterSpacing: 0.6),
            ),
            const Spacer(),
            Pressable(
              onTap: () => openPlan(context),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Kun rejasi ${plan.doneCount}/${plan.total}', style: T.footnote.copyWith(color: c.secondary)),
                Icon(Icons.chevron_right_rounded, size: 18, color: c.tertiary),
              ]),
            ),
          ]),
          if (!store.settings.routineSet) ...[
            const SizedBox(height: 8),
            Pressable(
              onTap: () => openRoutine(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Icon(Icons.schedule_rounded, size: 18, color: c.accent),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Kun tartibingizni sozlang: turish, ish, yotish', style: T.subhead.copyWith(color: c.accent))),
                  Icon(Icons.chevron_right_rounded, size: 18, color: c.accent),
                ]),
              ),
            ),
          ],
          if (open != null && open != s)
            notice(
              Icons.mosque_outlined,
              c.accent,
              '${open.title} hali o\'qilmagan · ${F.time(open.until!)} gacha',
              'O\'qidim',
              () => runStep(context, open, date),
            ),
          if (missed.isNotEmpty)
            notice(
              Icons.history_rounded,
              c.danger,
              'Qazo: ${missed.map((e) => e.prayer!.label).join(', ')}',
              'Qazo o\'qidim',
              () => markQazaFromList(context, missed, date),
            ),
          const SizedBox(height: 6),
          if (s == null && !_all) ...[
            const SizedBox(height: 4),
            Text('Barakalla! Bugungi reja bajarildi.', style: T.headline.copyWith(color: c.label)),
            const SizedBox(height: 4),
            Text('Endi dam oling va erta yoting.', style: T.callout.copyWith(color: c.secondary)),
          ] else
            for (var i = 0; i < shown.length; i++)
              StepRow(
                step: shown[i],
                current: shown[i] == s,
                missed: plan.isMissed(shown[i]),
                waiting: plan.isLate(shown[i]),
                last: i == shown.length - 1,
                open: _open == shown[i].id || (_open == null && shown[i] == s),
                timing: shown[i] == s ? timing : null,
                onToggleOpen: () => setState(() => _open = _open == shown[i].id ? '' : shown[i].id),
                onRun: () => runStep(context, shown[i], date),
                onSkip: () => skipStep(context, shown[i], date),
                onTime: () => editStepTime(context, shown[i]),
              ),
          if (steps.length > shown.length || _all)
            Pressable(
              onTap: () => setState(() => _all = !_all),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Flexible(
                    child: Text(
                      _all ? 'Yig\'ish' : 'Butun kunni ko\'rsatish (${steps.length})',
                      overflow: TextOverflow.ellipsis,
                      style: T.subhead.copyWith(color: c.accent),
                    ),
                  ),
                  Icon(_all ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 20, color: c.accent),
                ]),
              ),
            ),
          const SizedBox(height: 4),
          ProgressLine(value: plan.total == 0 ? 0 : plan.doneCount / plan.total, height: 4),
        ],
      ),
    );
  }
}

/// Bugungi kun qadam-baqadam: vaqt chizig'i.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});
  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  String? _open;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final now = DateTime.now();
    final date = F.dayOnly(now);
    final plan = DayPlan.build(store, date, now: now);
    final cur = plan.current;
    final w = DayPlan.workoutFor(store, date);

    return SubPage(
      title: 'Kun rejasi',
      actions: [IconBtn(Icons.tune_rounded, color: c.label, onTap: () => openPlanEditor(context))],
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 14),
          child: Text(
            'Namozlar vaqtga bog\'langan, qolgan ishlar kun bo\'yi bajariladi. Qadamni bosib, nima va qanday qilishni ko\'ring. '
            'Bugungi mashq: ${w == null ? 'dam olish kuni' : w.title}.',
            style: T.callout.copyWith(color: c.secondary, height: 1.4),
          ),
        ),
        Card0(
          padding: const EdgeInsets.fromLTRB(kPad, 6, kPad, 6),
          child: Column(
            children: [
              for (var i = 0; i < plan.steps.length; i++)
                StepRow(
                  step: plan.steps[i],
                  current: plan.steps[i] == cur,
                  missed: plan.isMissed(plan.steps[i]),
                  waiting: plan.isLate(plan.steps[i]),
                  last: i == plan.steps.length - 1,
                  open: _open == plan.steps[i].id || (_open == null && plan.steps[i] == cur),
                  onToggleOpen: () => setState(() => _open = _open == plan.steps[i].id ? '' : plan.steps[i].id),
                  onRun: () => runStep(context, plan.steps[i], date),
                  onSkip: () => skipStep(context, plan.steps[i], date),
                  onTime: () => editStepTime(context, plan.steps[i]),
                ),
            ],
          ),
        ),
        Section(
          footer: 'Qadamlarni yashirish, vaqtini o\'zgartirish yoki o\'zingiznikini qo\'shish mumkin.',
          children: [
            Cell(
              leading: const Glyph(Icons.tune_rounded),
              title: 'Rejani o\'zimga moslash',
              chevron: true,
              onTap: () => openPlanEditor(context),
            ),
          ],
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}

class StepRow extends StatelessWidget {
  const StepRow({
    this.timing,
    required this.step,
    required this.current,
    required this.missed,
    required this.waiting,
    required this.last,
    required this.open,
    required this.onToggleOpen,
    required this.onRun,
    required this.onSkip,
    required this.onTime,
  });
  final PlanStep step;
  final bool current, missed, waiting, last, open;
  final VoidCallback onToggleOpen, onRun, onSkip, onTime;
  final String? timing;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = step;
    final off = s.done || s.skipped;
    final dot = off ? c.accent : (current ? c.accent : (missed || waiting ? c.danger : c.tertiary));
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 46,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(F.time(s.time), style: T.footnote.copyWith(
                color: current ? c.accent : c.secondary,
                fontWeight: current ? FontWeight.w600 : FontWeight.w400,
              )),
            ),
          ),
          SizedBox(
            width: 24,
            child: Column(children: [
              const SizedBox(height: 15),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: s.done || current ? dot : Colors.transparent,
                  border: Border.all(color: s.skipped ? c.tertiary : dot, width: 2),
                ),
              ),
              if (!last) Expanded(child: Container(width: 2, color: c.separator)),
            ]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Pressable(
              onTap: onToggleOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(s.icon, size: 18, color: off ? c.tertiary : (current ? c.accent : c.secondary)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.title,
                          style: T.body.copyWith(
                            color: off ? c.tertiary : c.label,
                            decoration: off ? TextDecoration.lineThrough : null,
                            fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (s.done && s.qaza)
                        Text('qazo', style: T.caption.copyWith(color: c.secondary))
                      else if (s.skipped)
                        Text('o\'tkazildi', style: T.caption.copyWith(color: c.tertiary))
                      else if (missed)
                        Text('o\'tdi', style: T.caption.copyWith(color: c.danger))
                      else if (waiting && !current)
                        Text('bajarilmadi', style: T.caption.copyWith(color: c.danger)),
                      const SizedBox(width: 6),
                      Pressable(onTap: onRun, child: CheckDot(checked: s.done)),
                    ]),
                    if (timing != null) ...[
                      const SizedBox(height: 2),
                      Text(timing!, style: T.subhead.copyWith(color: c.accent)),
                    ],
                    if (open) ...[
                      const SizedBox(height: 6),
                      Text(s.how, style: T.footnote.copyWith(color: c.secondary, height: 1.4)),
                      if (!s.done) ...[
                        const SizedBox(height: 10),
                        if (s.skipped)
                          PrimaryButton(label: 'Qaytarish', onTap: onRun, tonal: true)
                        else
                          PrimaryButton(
                            label: missed && s.kind == StepKind.prayer ? 'Qazo o\'qidim' : s.actionLabel,
                            onTap: onRun,
                            tonal: !current,
                          ),
                        if (!s.skipped && (s.kind != StepKind.prayer || !s.fixed)) ...[
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            if (s.kind != StepKind.prayer) Pill(label: 'Bugun o\'tkazish', onTap: onSkip),
                            if (!s.fixed && s.kind != StepKind.task) Pill(label: 'Vaqtini o\'zgartirish', onTap: onTime),
                          ]),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
