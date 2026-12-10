import 'dart:async';

import 'package:flutter/services.dart';

import '../data/models.dart';
import '../data/store.dart';

class AlarmStatus {
  AlarmStatus({this.next = 0, this.last = 0, this.camera = false, this.fullScreen = true, this.xiaomi = false, this.available = false});
  final int next; // keyingi chalish, ms (0 = o'chiq)
  final int last; // oxirgi o'chirilgan vaqt, ms
  final bool camera;
  final bool fullScreen;
  final bool xiaomi;
  final bool available;
}

/// Ertalabki budilnik (Android): o'tirib-turib o'chiriladi.
class AlarmBridge {
  static const _ch = MethodChannel('tartibchim/system');
  static String? _sent;
  static Timer? _debounce;

  static Future<AlarmStatus> status() async {
    try {
      final m = Map<String, dynamic>.from(await _ch.invokeMethod('alarmStatus') as Map);
      return AlarmStatus(
        next: (m['next'] as num?)?.toInt() ?? 0,
        last: (m['last'] as num?)?.toInt() ?? 0,
        camera: m['camera'] == true,
        fullScreen: m['fullScreen'] != false,
        xiaomi: m['xiaomi'] == true,
        available: true,
      );
    } catch (_) {
      return AlarmStatus();
    }
  }

  /// Kun tartibi yoki budilnik sozlamasi o'zgarsa, Android tomonga yuboradi.
  static Future<void> sync(AppStore store, {bool force = false}) async {
    final s = store.settings;
    final args = {
      'on': s.alarmOn,
      'wake': s.wakeMin,
      'rest': s.restWakeMin,
      'days': s.workDays,
      'reps': s.alarmReps,
      'mode': s.alarmMode,
    };
    final sig = args.toString();
    if (!force && sig == _sent) return;
    try {
      await _ch.invokeMethod('alarmSave', args);
      _sent = sig;
    } catch (_) {}
  }

  static void syncSoon(AppStore store) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () => sync(store));
  }

  /// Budilnik mashq bilan o'chirilgan bo'lsa: rejadagi "Turish" belgilanadi va uyg'onish vaqti yoziladi.
  static Future<void> consume(AppStore store) async {
    final st = await status();
    if (st.last <= store.settings.alarmSeen) return;
    final t = DateTime.fromMillisecondsSinceEpoch(st.last);
    store.updateSettings((s) => s.alarmSeen = st.last);
    final now = DateTime.now();
    if (t.year != now.year || t.month != now.month || t.day != now.day) return;
    final d = DateTime(t.year, t.month, t.day);
    final log = store.day(d);
    if (!log.flag('up')) store.toggleExtra(d, 'up');
    if (log.extras[Extra.wake] == null) store.setExtra(d, Extra.wake, t.hour * 60 + t.minute);
  }

  static Future<void> _call(String m) async {
    try {
      await _ch.invokeMethod(m);
    } catch (_) {}
  }

  static Future<void> test() => _call('alarmTest');
  static Future<void> requestCamera() => _call('requestCamera');
  static Future<void> openFullScreen() => _call('openFullScreen');
  static Future<void> openAutostart() => _call('openAutostart');
}
