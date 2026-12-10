# Tartibchim

Kunni namoz vaqtlariga tayanib tartiblash, odatlarni mustahkamlash, nafs bilan kurashish va pulni nazorat qilish uchun Android ilova (Flutter).

## Ishga tushirish

Telefonni USB orqali ulang (Developer options → USB debugging yoqilgan bo'lsin), keyin:

```
flutter run
```

APK yig'ish:

```
flutter build apk --release
```

Tayyor fayl: `build/app/outputs/flutter-apk/app-release.apk`

## Tuzilma

```
lib/
  main.dart              ilova kirish nuqtasi, tema, eslatmalarni rejalash
  core/
    theme.dart           ranglar (light/dark), matn o'lchamlari
    ui.dart              umumiy komponentlar: Section, Cell, CheckDot, Sheet...
    format.dart          o'zbekcha sana, vaqt, pul formatlari
    wisdom.dart          kunlik oyat/hadis ma'nolari, SOS jumlalari
  data/
    models.dart          Habit, DayLog, Task, Txn, UrgeLog...
    store.dart           yagona holat (AppStore), SharedPreferences'da saqlash
    cities.dart          O'zbekiston shaharlari koordinatalari
  services/
    prayer.dart          namoz vaqtlari (adhan, Hanafiy, 15°)
    notify.dart          mahalliy eslatmalar
  screens/
    today.dart           Bugun: namozlar, 3 asosiy ish, odatlar, kechki hisob
    habits.dart          Odatlar: haftalik jadval, toza kunlar, tahlil
    sos.dart             SOS: 10 daqiqa, nafas, qadamlar, yozuv
    money.dart           Pul: kirim-chiqim, kategoriya limitlari
    me.dart              Men: statistika, kundalik, sozlamalar
    counter.dart         Tasbeh uslubidagi sanagich
    reflection.dart      Kechki hisob (muhosaba)
    protect.dart         Telefonni himoyalash qo'llanmasi
    onboarding.dart      Birinchi ochilish
```

## Dizayn qoidalari

- Bitta urg'u rangi (yashil), qolgani neytral. Gradient va soya yo'q.
- iOS uslubidagi guruhlangan ro'yxatlar, katta sarlavhalar, ingichka ajratgichlar.
- Shrift: Inter (sans serif).
- Barcha ma'lumot faqat telefonda saqlanadi.
