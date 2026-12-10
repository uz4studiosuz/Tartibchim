import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/theme.dart';
import 'data/store.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'services/alarm.dart';
import 'services/home_widget.dart';
import 'services/notify.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.transparent,
      statusBarColor: Colors.transparent,
    ),
  );

  final store = AppStore();
  await store.load();
  await Notify.init();
  store.onScheduleChanged = () => Notify.reschedule(store);
  if (store.settings.onboarded) Notify.reschedule(store);
  store.addListener(() {
    TodayWidgetSync.schedule(store);
    if (store.settings.onboarded) Notify.rescheduleSoon(store);
    AlarmBridge.syncSoon(store);
  });
  AlarmBridge.sync(store, force: true);
  AlarmBridge.consume(store);
  TodayWidgetSync.push(store);

  runApp(TartibchimApp(store: store));
}

class TartibchimApp extends StatefulWidget {
  const TartibchimApp({super.key, required this.store});
  final AppStore store;

  @override
  State<TartibchimApp> createState() => _TartibchimAppState();
}

class _TartibchimAppState extends State<TartibchimApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      widget.store.saveNow();
      TodayWidgetSync.push(widget.store);
    }
    if (state == AppLifecycleState.resumed && widget.store.settings.onboarded) {
      Notify.reschedule(widget.store);
      AlarmBridge.consume(widget.store);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: widget.store,
      child: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) => MaterialApp(
          title: 'Tartibchim',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: widget.store.settings.theme,
          locale: const Locale('uz'),
          supportedLocales: const [Locale('uz'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: widget.store.settings.onboarded
              ? const Shell()
              : const Onboarding(),
        ),
      ),
    );
  }
}
