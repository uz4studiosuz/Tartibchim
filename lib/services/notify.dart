import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/format.dart';
import '../data/models.dart';
import '../data/plan.dart';
import '../data/store.dart';
import 'prayer.dart';

/// Mahalliy eslatmalar. Internet kerak emas.
class Notify {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _prayerChannel = AndroidNotificationDetails(
    'prayer',
    'Namoz vaqtlari',
    channelDescription: 'Namoz vaqti kirganda eslatadi',
    importance: Importance.high,
    priority: Priority.high,
    icon: 'ic_stat_notify',
  );

  static const _dailyChannel = AndroidNotificationDetails(
    'daily',
    'Kundalik eslatmalar',
    channelDescription: 'Ertalabki reja, kechki hisob va tungi eslatma',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    icon: 'ic_stat_notify',
  );

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Tashkent'));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_notify'),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Notify.init: $e');
    }
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Aniq vaqtda (daqiqasida) eslatish mumkinmi.
  static Future<bool> canExact() async {
    if (!_ready) return false;
    try {
      return await _android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> enabled() async {
    if (!_ready) return false;
    try {
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Sinov: darhol bitta va 1 daqiqadan keyin yana bitta eslatma.
  static Future<bool> test() async {
    if (!_ready) return false;
    final ok = await requestPermission();
    await _plugin.show(
      id: 900,
      title: 'Tartibchim ishlayapti',
      body: 'Bu sinov eslatmasi. 1 daqiqadan keyin yana bittasi keladi.',
      notificationDetails: const NotificationDetails(android: _prayerChannel),
    );
    final exact = await canExact();
    await _plugin.zonedSchedule(
      id: 901,
      title: 'Kun rejasi eslatmasi ham ishlayapti',
      body: exact
          ? 'Namoz va kun rejasi qadamlari aynan vaqtida keladi.'
          : "Aniq vaqt ruxsati yo'q: eslatmalar bir oz kechikishi mumkin.",
      scheduledDate: tz.TZDateTime.now(tz.local).add(const Duration(minutes: 1)),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'plan_high',
          'Kun rejasi qadamlari',
          channelDescription: 'Kun rejasidagi har bir qadam boshida',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_notify',
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return ok;
  }

  static Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  /// Barcha eslatmalarni qaytadan rejalaydi. Ilova har ochilganda chaqiriladi,
  /// shuning uchun namoz eslatmalari kelgusi 4 kunga yetarli.
  static Timer? _debounce;

  /// Reja o'zgarganda (qadam bajarilsa, vaqt o'zgarsa) qisqa kutib qayta rejalaydi.
  static void rescheduleSoon(AppStore store) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 8), () => reschedule(store));
  }

  static Future<void> reschedule(AppStore store) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final s = store.settings;
      final exact = await canExact();
      final prayerMode = exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      final now = DateTime.now();

      if (s.notifyPrayers) {
        // Bugun va ertangi namozlar kun rejasi bilan birga rejalanadi (pastda).
        for (var d = 2; d < 4; d++) {
          final day = PrayerService.forDate(
            store.city,
            now.add(Duration(days: d)),
          );
          for (final p in Prayer.values) {
            final t = day.times[p]!;
            if (!t.isAfter(now)) continue;
            await _plugin.zonedSchedule(
              id: d * 10 + p.index,
              title: '${p.label} vaqti kirdi',
              body: _prayerBody(p),
              scheduledDate: tz.TZDateTime.from(t, tz.local),
              notificationDetails: const NotificationDetails(
                android: _prayerChannel,
              ),
              androidScheduleMode: prayerMode,
            );
          }
        }
      }

      // Kun rejasi: bugun va ertaga, har qadam boshida. Bildirishnomada
      // keyingi qadamgacha qolgan vaqt jonli sanaladi (ilova yopiq bo'lsa ham).
      final groups = <({DateTime time, List<PlanStep> steps})>[];
      for (var d = 0; d < 2; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        final plan = DayPlan.build(store, day, now: now);
        final byTime = <int, List<PlanStep>>{};
        for (final st in plan.steps) {
          if (st.done || st.skipped || !st.time.isAfter(now)) continue;
          final key = DateTime(st.time.year, st.time.month, st.time.day, st.time.hour, st.time.minute)
              .millisecondsSinceEpoch;
          (byTime[key] ??= []).add(st);
        }
        final keys = byTime.keys.toList()..sort();
        for (final k in keys) {
          groups.add((time: DateTime.fromMillisecondsSinceEpoch(k), steps: byTime[k]!));
        }
      }
      for (var i = 0; i < groups.length && i < 100; i++) {
        final g = groups[i];
        final prayers = g.steps.where((x) => x.kind == StepKind.prayer).toList();
        final others = g.steps.where((x) => x.kind != StepKind.prayer).toList();
        final showPrayer = prayers.isNotEmpty && s.notifyPrayers;
        final showOthers = others.isNotEmpty && s.notifyPlan;
        if (!showPrayer && !showOthers) continue;
        final next = i + 1 < groups.length ? groups[i + 1] : null;

        String title;
        String body;
        if (showPrayer) {
          final p = prayers.first.prayer!;
          title = '${p.label} vaqti kirdi';
          body = _prayerBody(p);
          if (showOthers) body += '\nBirga: ${others.map((x) => x.title).join(', ')}';
        } else {
          title = others.first.title;
          if (others.length > 1) title += ' va yana ${others.length - 1} ta';
          body = others.first.how;
        }
        if (next != null) {
          body += '\nKeyingi: ${next.steps.first.title} · ${F.time(next.time)}';
        }
        final toNext = next == null ? 0 : next.time.difference(g.time).inMilliseconds;
        final details = AndroidNotificationDetails(
          // Kanal muhimligini keyin o'zgartirib bo'lmaydi, shuning uchun yangi kanal: 'plan_high'.
          showPrayer ? 'prayer' : 'plan_high',
          showPrayer ? 'Namoz vaqtlari' : 'Kun rejasi qadamlari',
          channelDescription: showPrayer ? 'Namoz vaqti kirganda eslatadi' : 'Kun rejasidagi har bir qadam boshida',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          icon: 'ic_stat_notify',
          styleInformation: BigTextStyleInformation(body),
          showWhen: next != null,
          when: next?.time.millisecondsSinceEpoch,
          usesChronometer: next != null,
          chronometerCountDown: next != null,
          // Keyingi qadam yaqin bo'lsa ham kamida 30 daqiqa turadi, aks holda ko'rmay qolish mumkin.
          timeoutAfter: next != null ? toNext.clamp(30 * 60000, 64800000) : null,
        );
        await _plugin.zonedSchedule(
          id: 200 + i,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(g.time, tz.local),
          notificationDetails: NotificationDetails(android: details),
          androidScheduleMode: prayerMode,
        );
      }

      Future<void> daily(int id, int h, int m, String title, String body) =>
          _plugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: _nextAt(h, m),
            notificationDetails: const NotificationDetails(
              android: _dailyChannel,
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );

      // Kun rejasi yoqilgan bo'lsa, bu eslatmalar reja qadamlarida bor.
      if (s.notifyMorning && !s.notifyPlan) {
        await daily(
          100,
          7,
          30,
          'Bugungi reja',
          'Bugun bajaradigan 3 ta asosiy ishingizni yozing.',
        );
      }
      if (s.notifyEvening && !s.notifyPlan) {
        await daily(
          101,
          21,
          30,
          'Kechki hisob',
          'Bir daqiqa: bugun nima yaxshi bo\'ldi, ertaga nimani yaxshilaysiz?',
        );
      }
      if (s.notifyNight && !s.notifyPlan) {
        await daily(
          102,
          22,
          45,
          'Uxlash vaqti yaqin',
          'Telefonni yotoqxonadan tashqarida quvvatga qo\'ying.',
        );
      }

      Future<void> weekly(int id, int weekday, int h, int m, String title, String body) => _plugin.zonedSchedule(
            id: id,
            title: title,
            body: body,
            scheduledDate: _nextWeekday(weekday, h, m),
            notificationDetails: const NotificationDetails(android: _dailyChannel),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );

      if (s.notifyWeekly) {
        await weekly(110, DateTime.sunday, 20, 0, 'Hafta yakuni',
            'Haftalik tahlilni ko\'ring va keyingi haftaga bitta maqsad qo\'ying.');
      }
      if (s.notifyJuma) {
        await weekly(111, DateTime.thursday, 20, 0, 'Ertaga juma',
            'G\'usl qiling, kiyimni tayyorlang. Kahf surasini o\'qishni rejalang.');
        await weekly(112, DateTime.friday, 10, 0, 'Juma muborak',
            'Kahf surasi, ko\'p salovot va juma namoziga erta borish.');
      }
      if (s.notifyFast) {
        await weekly(113, DateTime.sunday, 21, 0, 'Ertaga dushanba',
            'Ro\'za tutmoqchi bo\'lsangiz, saharlikka turishni rejalang.');
        await weekly(114, DateTime.wednesday, 21, 0, 'Ertaga payshanba',
            'Ro\'za tutmoqchi bo\'lsangiz, saharlikka turishni rejalang.');
      }
    } catch (e) {
      debugPrint('Notify.reschedule: $e');
    }
  }

  static tz.TZDateTime _nextWeekday(int weekday, int h, int m) {
    var t = _nextAt(h, m);
    while (t.weekday != weekday) {
      t = t.add(const Duration(days: 1));
    }
    return t;
  }

  static tz.TZDateTime _nextAt(int h, int m) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  static String _prayerBody(Prayer p) => switch (p) {
    Prayer.bomdod => 'Kunni namoz bilan boshlang. Uyqudan namoz yaxshiroq.',
    Prayer.peshin => 'Ishni bir oz to\'xtating, tahorat oling.',
    Prayer.asr => 'Asr namozini kechiktirmang.',
    Prayer.shom => 'Shom vaqti qisqa, hozir o\'qib oling.',
    Prayer.xufton => 'Kunni xufton bilan yakunlang.',
  };
}
