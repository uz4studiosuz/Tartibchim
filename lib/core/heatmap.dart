import 'package:flutter/material.dart';

import 'format.dart';
import 'theme.dart';
import 'ui.dart';

/// GitHub uslubidagi faollik xaritasi: har bir katak bitta kun,
/// ustunlar haftalar (Du..Ya), rang to'qligi bajarilish darajasi.
class Heatmap extends StatelessWidget {
  const Heatmap({
    super.key,
    required this.value,
    this.onTapDay,
    this.targetCell = 13,
  });

  /// 0..1 oralig'ida bajarilish. 0 = hech narsa.
  final double Function(DateTime day) value;
  final ValueChanged<DateTime>? onTapDay;
  final double targetCell;

  static const _gap = 3.0;
  static const _labelW = 22.0;
  static const _monthH = 16.0;
  static const _months = [
    'Yan',
    'Fev',
    'Mar',
    'Apr',
    'May',
    'Iyn',
    'Iyl',
    'Avg',
    'Sen',
    'Okt',
    'Noy',
    'Dek',
  ];

  static Color colorFor(BuildContext context, double v) {
    final c = context.c;
    if (v <= 0) return c.fill;
    final a = v < 0.34
        ? 0.28
        : v < 0.67
        ? 0.5
        : v < 1
        ? 0.75
        : 1.0;
    return c.accent.withValues(alpha: a);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final today = F.dayOnly(DateTime.now());
    return LayoutBuilder(
      builder: (context, box) {
        final avail = box.maxWidth - _labelW;
        final weeks = ((avail + _gap) / (targetCell + _gap)).floor().clamp(
          4,
          53,
        );
        final cell = (avail - _gap * (weeks - 1)) / weeks;
        final thisMonday = today.subtract(Duration(days: today.weekday - 1));
        final start = DateTime(
          thisMonday.year,
          thisMonday.month,
          thisMonday.day - 7 * (weeks - 1),
        );

        // Oy nomlari: oy almashgan ustun tepasiga.
        final monthLabels = <Widget>[];
        int? lastMonth;
        for (var w = 0; w < weeks; w++) {
          final d = DateTime(start.year, start.month, start.day + 7 * w);
          if (d.month != lastMonth) {
            if (lastMonth != null || d.day <= 7) {
              monthLabels.add(
                Positioned(
                  left: _labelW + w * (cell + _gap),
                  top: 0,
                  child: Text(
                    _months[d.month - 1],
                    style: T.caption.copyWith(color: c.secondary, fontSize: 10),
                  ),
                ),
              );
            }
            lastMonth = d.month;
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: _monthH,
              width: box.maxWidth,
              child: Stack(clipBehavior: Clip.none, children: monthLabels),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _labelW,
                  child: Column(
                    children: List.generate(
                      7,
                      (r) => SizedBox(
                        height: cell + (r < 6 ? _gap : 0),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            height: cell,
                            child: r.isEven && r < 6
                                ? Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      F.weekdaysShort[r],
                                      style: T.caption.copyWith(
                                        color: c.secondary,
                                        fontSize: 9.5,
                                        height: 1,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                for (var w = 0; w < weeks; w++) ...[
                  if (w > 0) const SizedBox(width: _gap),
                  Column(
                    children: List.generate(7, (r) {
                      final d = DateTime(
                        start.year,
                        start.month,
                        start.day + 7 * w + r,
                      );
                      final future = d.isAfter(today);
                      final isToday = d == today;
                      return Padding(
                        padding: EdgeInsets.only(bottom: r < 6 ? _gap : 0),
                        child: GestureDetector(
                          onTap: future || onTapDay == null
                              ? null
                              : () => onTapDay!(d),
                          child: Container(
                            width: cell,
                            height: cell,
                            decoration: BoxDecoration(
                              color: future
                                  ? Colors.transparent
                                  : colorFor(context, value(d)),
                              borderRadius: BorderRadius.circular(cell * 0.22),
                              border: isToday
                                  ? Border.all(color: c.label, width: 1.2)
                                  : null,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Kam',
                  style: T.caption.copyWith(color: c.secondary, fontSize: 10),
                ),
                const SizedBox(width: 5),
                for (final v in const [0.0, 0.2, 0.5, 0.8, 1.0]) ...[
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: colorFor(context, v),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  const SizedBox(width: 3),
                ],
                const SizedBox(width: 2),
                Text(
                  'Ko\'p',
                  style: T.caption.copyWith(color: c.secondary, fontSize: 10),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Streak ko'rsatkichlari qatori: joriy, eng uzoq, jami.
class StreakStats extends StatelessWidget {
  const StreakStats({
    super.key,
    required this.current,
    required this.best,
    required this.total,
    this.unit = 'kun',
  });
  final int current;
  final int best;
  final int total;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget item(String v, String l, {bool accent = false}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  v,
                  style: T.title.copyWith(
                    color: accent ? c.accent : c.label,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(width: 3),
                Text(unit, style: T.footnote.copyWith(color: c.secondary)),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: T.footnote.copyWith(color: c.secondary),
          ),
        ],
      ),
    );
    return Row(
      children: [
        item('$current', 'Joriy streak', accent: current > 0),
        item('$best', 'Eng uzoq'),
        item('$total', 'Jami'),
      ],
    );
  }
}

/// Kun ustiga bosilganda qisqa ma'lumot.
void showDayInfo(BuildContext context, DateTime d, String text) {
  toast(context, '${F.shortDate(d)}, ${F.weekdays[d.weekday - 1]}: $text');
}
