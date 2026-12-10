import 'package:flutter/services.dart';

class AppInfo {
  const AppInfo(this.pkg, this.label);
  final String pkg;
  final String label;
}

/// Bloklash holati va sozlamalari (Android tomonda saqlanadi).
class BlockStatus {
  BlockStatus({
    this.serviceOn = false,
    this.apps = const {},
    this.enabled = false,
    this.until = 0,
    this.today = 0,
    this.total = 0,
    this.battery = false,
    this.sdk = 0,
    this.available = false,
    this.limits = const {},
    this.usage = const {},
    this.schedOn = false,
    this.schedFrom = 22 * 60 + 30,
    this.schedTo = 6 * 60,
    this.schedApps = const {},
    this.softApps = const {},
    this.softLeft = 3,
  });

  final bool serviceOn;
  final Set<String> apps; // doimiy bloklash
  final bool enabled;
  final int until; // qulf tugashi, millisekund
  final int today;
  final int total;
  final bool battery;
  final int sdk;
  final bool available; // native qism bormi (testda yo'q)
  final Map<String, int> limits; // paket -> daqiqa
  final Map<String, int> usage; // paket -> bugungi soniya
  final bool schedOn; // tungi bloklash
  final int schedFrom; // daqiqa
  final int schedTo;
  final Set<String> schedApps;
  final Set<String> softApps; // yumshoq: kutib, 5 daqiqaga ochsa bo'ladi
  final int softLeft;

  DateTime? get lockedUntil {
    final u = DateTime.fromMillisecondsSinceEpoch(until);
    return u.isAfter(DateTime.now()) ? u : null;
  }

  bool get active => (enabled || lockedUntil != null) && apps.isNotEmpty;

  BlockStatus copyWith({
    Set<String>? apps,
    bool? enabled,
    int? until,
    Map<String, int>? limits,
    bool? schedOn,
    int? schedFrom,
    int? schedTo,
    Set<String>? schedApps,
    Set<String>? softApps,
  }) =>
      BlockStatus(
        serviceOn: serviceOn,
        apps: apps ?? this.apps,
        enabled: enabled ?? this.enabled,
        until: until ?? this.until,
        today: today,
        total: total,
        battery: battery,
        sdk: sdk,
        available: available,
        limits: limits ?? this.limits,
        usage: usage,
        schedOn: schedOn ?? this.schedOn,
        schedFrom: schedFrom ?? this.schedFrom,
        schedTo: schedTo ?? this.schedTo,
        schedApps: schedApps ?? this.schedApps,
        softApps: softApps ?? this.softApps,
        softLeft: softLeft,
      );
}

/// Android bilan aloqa: ilovalarni bloklash, ruxsatlar.
class SystemBridge {
  static const _ch = MethodChannel('tartibchim/system');

  /// Ko'p tarqalgan chalg'ituvchi ilovalar (paket -> nom).
  static const suggested = {
    'com.instagram.android': 'Instagram',
    'com.google.android.youtube': 'YouTube',
    'com.zhiliaoapp.musically': 'TikTok',
    'com.ss.android.ugc.trill': 'TikTok',
    'org.telegram.messenger': 'Telegram',
    'org.telegram.messenger.web': 'Telegram',
    'org.thunderdog.challegram': 'Telegram X',
    'com.android.chrome': 'Chrome',
    'com.facebook.katana': 'Facebook',
    'com.facebook.lite': 'Facebook Lite',
    'com.twitter.android': 'X',
    'com.snapchat.android': 'Snapchat',
    'com.pinterest': 'Pinterest',
    'com.reddit.frontpage': 'Reddit',
    'video.like': 'Likee',
    'com.vkontakte.android': 'VK',
    'com.opera.browser': 'Opera',
    'com.opera.mini.native': 'Opera Mini',
    'org.mozilla.firefox': 'Firefox',
    'com.sec.android.app.sbrowser': 'Samsung Internet',
    'com.yandex.browser': 'Yandex Browser',
    'com.microsoft.emmx': 'Edge',
    'com.UCMobile.intl': 'UC Browser',
    'com.mi.globalbrowser': 'Mi Browser',
    'com.google.android.googlequicksearchbox': 'Google',
  };

  /// Ish uchun kerak bo'lishi mumkin: tungi bloklashda "yumshoq" qo'yiladi.
  static const workApps = {'org.telegram.messenger', 'org.telegram.messenger.web', 'org.thunderdog.challegram'};

  static Map<String, int> _intMap(Object? o) =>
      o is Map ? o.map((k, v) => MapEntry(k as String, (v as num).toInt())) : {};

  static Set<String> _set(Object? o) => (o as List? ?? []).cast<String>().toSet();

  static Future<BlockStatus> status() async {
    try {
      final m = Map<String, dynamic>.from(await _ch.invokeMethod('status') as Map);
      return BlockStatus(
        serviceOn: m['serviceOn'] == true,
        apps: _set(m['apps']),
        enabled: m['enabled'] == true,
        until: (m['until'] as num?)?.toInt() ?? 0,
        today: (m['today'] as num?)?.toInt() ?? 0,
        total: (m['total'] as num?)?.toInt() ?? 0,
        battery: m['battery'] == true,
        sdk: (m['sdk'] as num?)?.toInt() ?? 0,
        available: true,
        limits: _intMap(m['limits']),
        usage: _intMap(m['usage']),
        schedOn: m['schedOn'] == true,
        schedFrom: (m['schedFrom'] as num?)?.toInt() ?? 22 * 60 + 30,
        schedTo: (m['schedTo'] as num?)?.toInt() ?? 6 * 60,
        schedApps: _set(m['schedApps']),
        softApps: _set(m['softApps']),
        softLeft: (m['softLeft'] as num?)?.toInt() ?? 3,
      );
    } catch (_) {
      return BlockStatus();
    }
  }

  /// null: saqlandi, aks holda xato matni.
  static Future<String?> save(BlockStatus s) async {
    try {
      return await _ch.invokeMethod<String?>('save', {
        'apps': s.apps.toList(),
        'enabled': s.enabled,
        'until': s.until,
        'limits': s.limits,
        'schedOn': s.schedOn,
        'schedFrom': s.schedFrom,
        'schedTo': s.schedTo,
        'schedApps': s.schedApps.toList(),
        'softApps': s.softApps.toList(),
      });
    } catch (e) {
      return 'Saqlab bo\'lmadi';
    }
  }

  static Future<List<AppInfo>> apps() async {
    try {
      final l = await _ch.invokeMethod('apps') as List;
      return l.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return AppInfo(m['pkg'] as String, m['label'] as String);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _call(String m) async {
    try {
      await _ch.invokeMethod(m);
    } catch (_) {}
  }

  static Future<void> openAccessibility() => _call('openAccessibility');
  static Future<void> openAppInfo() => _call('openAppInfo');
  static Future<void> requestBattery() => _call('requestBattery');
}
