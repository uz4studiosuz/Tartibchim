import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'prayer.dart';

/// Bosh ekran vidjetiga ma'lumot yuboradi. Keyingi namozni vidjet o'zi
/// saqlangan vaqtlar ro'yxatidan tanlaydi, shuning uchun ilova yopiq bo'lsa ham to'g'ri qoladi.
class TodayWidgetSync {
  static Timer? _debounce;

  static void schedule(AppStore store) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => push(store));
  }

  static Future<void> push(AppStore store) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final now = DateTime.now();
      final today = PrayerService.forDate(store.city, now);
      final tomorrow = PrayerService.forDate(store.city, now.add(const Duration(days: 1)));
      final entries = [
        for (final p in Prayer.values) '${p.label}=${today.times[p]!.millisecondsSinceEpoch}',
        for (final p in Prayer.values) '${p.label}=${tomorrow.times[p]!.millisecondsSinceEpoch}',
      ];
      final next = PrayerService.next(store.city, now);
      final log = store.peekDay(now);
      final streak = store.streakOn(store.activeDay);
      final habitsDone = store.habits.where((h) => store.habitDone(log, h)).length;
      await HomeWidget.saveWidgetData<String>('times', entries.join(';'));
      await HomeWidget.saveWidgetData<String>('next', '${next.prayer.label} · ${F.time(next.time)}');
      await HomeWidget.saveWidgetData<String>('score', '${(store.dayScore(now) * 100).round()}%');
      await HomeWidget.saveWidgetData<String>('day', F.key(now));
      await HomeWidget.saveWidgetData<String>(
        'line',
        'Namoz ${log?.prayers.length ?? 0}/5 · Odat $habitsDone/${store.habits.length}'
            '${streak > 0 ? ' · $streak kun ketma-ket' : ''}',
      );
      await HomeWidget.updateWidget(qualifiedAndroidName: 'uz.tartibchim.tartibchim.TodayWidget');
    } catch (e) {
      debugPrint('TodayWidgetSync: $e');
    }
  }
}
