import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tartibchim/data/models.dart';
import 'package:tartibchim/data/store.dart';
import 'package:tartibchim/data/plan.dart';
import 'package:tartibchim/main.dart';
import 'package:tartibchim/screens/blocker_screen.dart';
import 'package:tartibchim/screens/plan_editor.dart';
import 'package:tartibchim/screens/plan_screen.dart';
import 'package:tartibchim/screens/routine_screen.dart';
import 'package:tartibchim/screens/weekly.dart';
import 'package:tartibchim/services/prayer.dart';

Future<AppStore> _store({
  bool onboarded = true,
  ThemeMode theme = ThemeMode.light,
}) async {
  SharedPreferences.setMockInitialValues({});
  final s = AppStore();
  await s.load();
  s.settings
    ..onboarded = onboarded
    ..name = 'Aziz'
    ..balanceAsked = true
    ..theme = theme;
  final now = DateTime.now();
  s.addTask(now, 'Hisobotni tugatish');
  s.addTask(now, 'Onamga qo\'ng\'iroq');
  s.addTxn(
    Txn(id: 'a', amount: 4500000, income: true, category: 'salary', date: now),
  );
  s.addTxn(
    Txn(
      id: 'b',
      amount: 85000,
      income: false,
      category: 'food',
      date: now,
      note: 'Bozor',
    ),
  );
  s.setLimit('food', 1500000);
  s.logUrge(
    UrgeLog(time: now, resisted: true, place: 'Yotoqda', feeling: 'Zerikish'),
  );
  return s;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('namoz vaqtlari tartibli', () {
    final s = AppStore();
    final t = PrayerService.forDate(s.city, DateTime(2026, 12, 9));
    final list = Prayer.values.map((p) => t.times[p]!).toList();
    for (var i = 1; i < list.length; i++) {
      expect(list[i].isAfter(list[i - 1]), isTrue);
    }
    // ignore: avoid_print
    print(Prayer.values.map((p) => '${p.label} ${t.times[p]}').join('\n'));
  });

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('barcha tablar chiziladi ($theme)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final store = await _store(theme: theme);
      await tester.pumpWidget(TartibchimApp(store: store));
      await tester.pump();
      expect(find.byType(NowCard), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Asosiy 3 ish'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Asosiy 3 ish'), findsOneWidget);

      for (final tab in ['Odatlar', 'Pul', 'Men', 'Bugun']) {
        await tester.tap(find.text(tab).last);
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.tap(find.text('Odatlar').last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Faollik'), findsOneWidget);
      await tester.ensureVisible(find.text('Besh vaqt namoz'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Besh vaqt namoz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Bajarilgan kunlar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tartib bo\'limlari, mashq taymeri', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = await _store();
    await tester.pumpWidget(TartibchimApp(store: store));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Asosiy 3 ish'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Asosiy 3 ish'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Mashq boshlash'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Mashq boshlash'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Tabata, 4 daqiqa'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Boshlash'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Tayyorlaning'), findsOneWidget);

    // "Keyingisi" tugmasi tayyorgarlikni o'tkazib, birinchi mashqni boshlaydi.
    await tester.tap(find.byIcon(Icons.skip_next_rounded));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('O\'tirib-turish'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox()); // taymerni yopish
  });

  testWidgets('pul: birinchi kirishda balans so\'raladi', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = await _store();
    store.settings.balanceAsked = false;
    await tester.pumpWidget(TartibchimApp(store: store));
    await tester.pump();
    await tester.tap(find.text('Pul').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Hozir qancha pulingiz bor?'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '2500000');
    await tester.pump();
    await tester.tap(find.text('Saqlash'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.balance, 2500000);
    expect(store.settings.balanceAsked, isTrue);
  });

  testWidgets('onboarding va SOS', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = await _store(onboarded: false);
    await tester.pumpWidget(TartibchimApp(store: store));
    await tester.pump();
    expect(find.text('Kichikdan boshlang'), findsOneWidget);

    store.updateSettings((s) => s.onboarded = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('SOS'), findsOneWidget);
    await tester.tap(find.text('SOS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Yiqildim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('haftalik tahlil, maqsadlar, zaxira', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = await _store();
    final now = DateTime.now();
    store.setExtra(now, Extra.bed, 23 * 60);
    store.setExtra(now, Extra.wake, 6 * 60 + 30);
    expect(Extra.sleepMinutes(store.peekDay(now)), 7 * 60 + 30);
    store.upsertGoal(Goal(id: 'g1', title: 'Zaxira', target: 1000000, saved: 250000));
    store.setWeekGoal(now, 'Har kuni bomdod');
    expect(store.habits.any((h) => h.id == 'family'), isTrue);

    final json = store.exportJson();
    store.goals.clear();
    store.weekGoals.clear();
    await store.importJson(json);
    expect(store.goals.single.saved, 250000);
    expect(store.weekGoals.values.single, 'Har kuni bomdod');
    expect(Extra.sleepMinutes(store.peekDay(now)), 7 * 60 + 30);
    await expectLater(store.importJson('{"x":1}'), throwsFormatException);

    await tester.pumpWidget(TartibchimApp(store: store));
    await tester.pump();
    await tester.tap(find.text('Pul').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(find.text('Zaxira'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('25%'), findsOneWidget);
    expect(tester.takeException(), isNull);
    openWeekly(tester.element(find.byType(Scaffold).first));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Natijalar'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Har kuni bomdod'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Har kuni bomdod'), findsOneWidget);
    expect(tester.takeException(), isNull);

  });

  testWidgets('kun rejasi va bloklash sahifasi', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = await _store();
    for (final h in [6, 9, 13, 17, 21, 23]) {
      final now = DateTime(2026, 12, 11, h, 5); // juma
      final plan = DayPlan.build(store, now, now: now);
      expect(plan.steps.length, greaterThan(15));
      for (var i = 1; i < plan.steps.length; i++) {
        expect(!plan.steps[i].time.isBefore(plan.steps[i - 1].time), isTrue);
      }
      expect(plan.steps.any((s) => s.extraKey == Extra.jumaKahf), isTrue);
      expect(plan.current, isNotNull);
    }
    expect(DayPlan.workoutFor(store, DateTime(2026, 12, 13)), isNull); // yakshanba dam

    await tester.pumpWidget(TartibchimApp(store: store));
    await tester.pump();
    expect(find.byType(NowCard), findsOneWidget);
    openPlan(tester.element(find.byType(Scaffold).first));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Kun rejasi'), findsWidgets);
    expect(tester.takeException(), isNull);

    openBlocker(tester.element(find.byType(Scaffold).first));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Bloklash faqat Android telefonda ishlaydi.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('joriy qadam, sozlash, o\'tkazish', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = await _store();
    final day = DateTime(2026, 12, 9); // chorshanba
    store.settings.prayerLadder = false; // barcha namozlar rejada
    final times = PrayerService.forDate(store.city, day).times;

    // Namoz vaqti kirgan bo'lsa, eski erkin qadamlardan oldin namoz chiqadi.
    final now = times[Prayer.shom]!.add(const Duration(minutes: 8));
    var plan = DayPlan.build(store, day, now: now);
    expect(plan.current?.prayer, Prayer.shom);
    expect(plan.steps.where((s) => s.fixed).every((s) => s.kind == StepKind.prayer), isTrue);
    // Erkin qadam hech qachon "o'tdi" bo'lmaydi.
    expect(plan.steps.where((s) => !s.fixed).any(plan.isMissed), isFalse);
    expect(plan.upcoming(plan.current), isNotNull);

    // Shom o'qilgach, kechikkan erkin qadam chiqadi (namoz emas).
    store.togglePrayer(day, Prayer.shom);
    plan = DayPlan.build(store, day, now: now);
    expect(plan.current?.fixed, isFalse);

    // O'tkazish qadamni joriy bo'lishdan chiqaradi.
    final first = plan.current!;
    store.setExtra(day, 'skip_${first.id}', 1);
    plan = DayPlan.build(store, day, now: now);
    expect(plan.current?.id, isNot(first.id));

    // Yashirish, vaqtni o'zgartirish, o'z qadami.
    store.setPlanHidden('h_read', true);
    store.setPlanTime('h_m_water', 5 * 60);
    store.upsertCustomStep(CustomStep(id: 'c1', title: 'Dadam bilan gaplashish', minute: 20 * 60));
    plan = DayPlan.build(store, day, now: now);
    expect(plan.steps.any((s) => s.id == 'h_read'), isFalse);
    expect(plan.steps.firstWhere((s) => s.id == 'h_m_water').time.hour, 5);
    expect(plan.steps.any((s) => s.title == 'Dadam bilan gaplashish'), isTrue);
    expect(DayPlan.catalog(store, day).any((s) => s.id == 'h_read'), isTrue); // sozlashda ko'rinadi
    for (var i = 1; i < plan.steps.length; i++) {
      expect(!plan.steps[i].time.isBefore(plan.steps[i - 1].time), isTrue);
    }

    // Yengil rejim va zaxiradan tiklash sozlamalarni saqlaydi.
    store.hideMany(DayPlan.easyHide(store, day));
    final json = store.exportJson();
    store.resetPlan();
    expect(store.planHidden, isEmpty);
    await store.importJson(json);
    expect(store.planHidden, isNotEmpty);
    expect(store.customSteps.single.title, 'Dadam bilan gaplashish');
    expect(store.planTimes['h_m_water'], 5 * 60);

    // Ekranlar chiziladi.
    await tester.pumpWidget(TartibchimApp(store: store));
    await tester.pump();
    openPlanEditor(tester.element(find.byType(Scaffold).first));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Rejani sozlash'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets("kun tartibi: ish kuni, juma g'usli, sozlash sahifasi", (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final store = await _store();
    store.settings.prayerLadder = false;
    ids(DateTime d) => DayPlan.build(store, d, now: d).steps.map((e) => e.id).toList();

    final wed = DateTime(2026, 12, 9);
    final w = ids(wed);
    for (final id in ['up', 'leave', 'home', 'sleep', 'mworkout', 'workout', 'plan']) {
      expect(w, contains(id));
    }
    // Yakshanba: dam olish, yurish va hafta tahlili.
    final sun = ids(DateTime(2026, 12, 13));
    expect(sun, containsAll(['walk', 'weekly']));
    expect(sun, isNot(contains('leave')));

    // Juma g'usli bomdoddan keyin, ishga chiqishdan oldin.
    final fri = DateTime(2026, 12, 11);
    final fp = DayPlan.build(store, fri, now: fri).steps;
    final gusl = fp.firstWhere((e) => e.extraKey == Extra.jumaGusl);
    final fajr = fp.firstWhere((e) => e.id == 'p_bomdod');
    final leave = fp.firstWhere((e) => e.id == 'leave');
    expect(gusl.time.isBefore(fajr.time), isFalse);
    expect(gusl.time.isBefore(leave.time), isTrue);
    expect(fp.any((e) => e.title == 'Juma namozi'), isTrue);

    // Payshanba kechasi tanlansa, belgi juma kuniga yoziladi.
    store.settings.guslThursday = true;
    final thu = DayPlan.build(store, DateTime(2026, 12, 10), now: DateTime(2026, 12, 10)).steps;
    expect(thu.firstWhere((e) => e.id == 'x_gusl_thu').dayOffset, 1);
    expect(DayPlan.build(store, fri, now: fri).steps.any((e) => e.extraKey == Extra.jumaGusl), isFalse);

    // Namoz bosqichi: 1-hafta faqat bomdod va xufton.
    store.settings.prayerLadder = true;
    store.settings.routineSince = wed.millisecondsSinceEpoch;
    final pr = DayPlan.build(store, wed, now: wed).steps.where((e) => e.prayer != null).length;
    expect(pr, lessThanOrEqualTo(5));

    await tester.pumpWidget(TartibchimApp(store: store));
    await tester.pump();
    openRoutine(tester.element(find.byType(Scaffold).first));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Kun tartibi'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test("namoz 40 daqiqa, bajarilmadi, qazo", () async {
    final store = await _store();
    store.settings.prayerLadder = false;
    final day = DateTime(2026, 12, 9);
    final xufton = PrayerService.forDate(store.city, day).times[Prayer.xufton]!;

    // Xufton kirganidan 10 daqiqa keyin u HOZIR.
    var plan = DayPlan.build(store, day, now: xufton.add(const Duration(minutes: 10)));
    expect(plan.current?.prayer, Prayer.xufton);

    // 70 daqiqadan keyin xufton yo'l beradi, lekin "o'qilmagan" eslatmasi qoladi.
    final later = xufton.add(const Duration(minutes: 70));
    plan = DayPlan.build(store, day, now: later);
    expect(plan.current?.prayer, isNull);
    expect(plan.openFixed?.prayer, Prayer.xufton);

    // Ertalabki qadam kechqurun "bajarilmadi", lekin hozirgi qadam emas.
    final up = plan.steps.firstWhere((e) => e.id == 'up');
    expect(plan.isLate(up), isTrue);
    expect(plan.current?.id, isNot('up'));

    // Vaqti chiqqan namoz: qazo bo'lib belgilanadi.
    expect(plan.missedPrayers.map((e) => e.prayer), contains(Prayer.bomdod));
    store.markPrayer(day, Prayer.bomdod, qaza: true);
    plan = DayPlan.build(store, day, now: later);
    final b = plan.steps.firstWhere((e) => e.prayer == Prayer.bomdod);
    expect(b.done && b.qaza, isTrue);
    expect(plan.missedPrayers.map((e) => e.prayer), isNot(contains(Prayer.bomdod)));
    store.togglePrayer(day, Prayer.bomdod);
    expect(store.day(day).flag(AppStore.qazaKey(Prayer.bomdod)), isFalse);
  });
}
