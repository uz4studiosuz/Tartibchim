import 'package:adhan/adhan.dart' as adhan;

import '../data/cities.dart';
import '../data/models.dart';

class PrayerDay {
  PrayerDay(this.times, this.sunrise);
  final Map<Prayer, DateTime> times;
  final DateTime sunrise;
}

class NextPrayer {
  NextPrayer(this.prayer, this.time);
  final Prayer prayer;
  final DateTime time;
}

/// Namoz vaqtlari internetsiz, astronomik hisob bilan.
/// O'zbekiston musulmonlari idorasi jadvaliga (namozvaqti.uz) moslangan:
/// bomdod 15.3°, xufton 15°, Hanafiy asr, peshin +5 daqiqa, shom +1 daqiqa.
/// Toshkent va Farg'ona uchun 2026-12-09 jadvali bilan daqiqasigacha tekshirilgan.
class PrayerService {
  /// Mahalliy masjid jadvaliga moslash: namoz -> +/- daqiqa.
  static Map<Prayer, int> adjust = {};

  static adhan.CalculationParameters get _params {
    final p = adhan.CalculationMethod.other.getParameters()
      ..fajrAngle = 15.3
      ..ishaAngle = 15
      ..madhab = adhan.Madhab.hanafi;
    p.adjustments.dhuhr = 5;
    p.adjustments.maghrib = 1;
    return p;
  }

  static PrayerDay forDate(City city, DateTime date) {
    final pt = adhan.PrayerTimes(
      adhan.Coordinates(city.lat, city.lng),
      adhan.DateComponents.from(date),
      _params,
    );
    DateTime a(Prayer p, DateTime t) => t.toLocal().add(Duration(minutes: adjust[p] ?? 0));
    return PrayerDay({
      Prayer.bomdod: a(Prayer.bomdod, pt.fajr),
      Prayer.peshin: a(Prayer.peshin, pt.dhuhr),
      Prayer.asr: a(Prayer.asr, pt.asr),
      Prayer.shom: a(Prayer.shom, pt.maghrib),
      Prayer.xufton: a(Prayer.xufton, pt.isha),
    }, pt.sunrise.toLocal());
  }

  static NextPrayer next(City city, DateTime now) {
    final today = forDate(city, now);
    for (final p in Prayer.values) {
      final t = today.times[p]!;
      if (t.isAfter(now)) return NextPrayer(p, t);
    }
    final tomorrow = forDate(city, now.add(const Duration(days: 1)));
    return NextPrayer(Prayer.bomdod, tomorrow.times[Prayer.bomdod]!);
  }

  /// Hozir qaysi namoz vaqti ichidamiz (masalan, Asr kirib, Shom hali kirmagan).
  static Prayer? current(City city, DateTime now) {
    final today = forDate(city, now);
    Prayer? cur;
    for (final p in Prayer.values) {
      if (!today.times[p]!.isAfter(now)) cur = p;
    }
    // Bomdod vaqti quyosh chiqqanda tugaydi.
    if (cur == Prayer.bomdod && now.isAfter(today.sunrise)) return null;
    return cur;
  }
}
