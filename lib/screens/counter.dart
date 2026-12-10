import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';

/// Sanoqli odat uchun katta tugmali sanagich (tasbeh kabi).
Future<void> openCounter(BuildContext context, Habit h, DateTime date) {
  return showSheet(context, _Counter(habit: h, date: date), full: true);
}

class _Counter extends StatelessWidget {
  const _Counter({required this.habit, required this.date});
  final Habit habit;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final v = store.day(date).habits[habit.id] ?? 0;
    final done = v >= habit.target;
    final size = MediaQuery.sizeOf(context).width * 0.62;

    void add(int n) {
      final nv = (v + n).clamp(0, 99999);
      if (nv >= habit.target && v < habit.target) {
        HapticFeedback.heavyImpact();
      } else if (nv % 33 == 0 && n > 0) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
      store.setHabitCount(date, habit, nv);
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetBar(title: habit.title, showDone: false),
          const SizedBox(height: 28),
          Text(
            '${habit.target} ${habit.unit}'.trim(),
            style: T.subhead.copyWith(color: c.secondary),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => add(1),
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: (v / habit.target).clamp(0, 1).toDouble(),
                      strokeWidth: 6,
                      strokeCap: StrokeCap.round,
                      backgroundColor: c.fill,
                      color: c.accent,
                    ),
                  ),
                  Container(
                    width: size - 28,
                    height: size - 28,
                    decoration: BoxDecoration(
                      color: done ? c.accentSoft : c.surface,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$v',
                          style: T.number.copyWith(
                            fontSize: 64,
                            color: c.label,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          done ? 'Bajarildi' : 'Bosing',
                          style: T.subhead.copyWith(
                            color: done ? c.accent : c.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPad),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                Pill(label: '−1', onTap: v > 0 ? () => add(-1) : null),
                Pill(label: '+10', onTap: () => add(10)),
                Pill(label: '+33', onTap: () => add(33)),
                Pill(label: 'Nol', onTap: v > 0 ? () => add(-v) : null),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
