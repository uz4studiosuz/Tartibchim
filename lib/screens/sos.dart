import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../core/wisdom.dart';
import '../data/models.dart';
import '../data/store.dart';

Future<void> openSos(BuildContext context) {
  thud();
  return Navigator.of(context, rootNavigator: true).push(
    CupertinoPageRoute(
      fullscreenDialog: true,
      builder: (_) => const SosScreen(),
    ),
  );
}

/// Xohish kelganda: 10 daqiqa, nafas, aniq qadamlar.
class SosScreen extends StatefulWidget {
  const SosScreen({super.key});
  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  static const _total = Duration(minutes: 10);
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);
  late final Timer _timer;
  final _started = DateTime.now();
  Duration _left = _total;
  final _done = <int>{};

  static const _steps = [
    'Joyingizni o\'zgartiring: xonadan chiqing, odamlar bor joyga boring',
    'Tahorat oling, yuzingizni sovuq suv bilan yuving',
    '20 ta otjimaniya yoki 30 ta o\'tirib-turish qiling',
    '33 marta «Astag\'firulloh» deng',
    'Ayolingiz yoki yaqin do\'stingiz bilan gaplashing',
    'Telefonni boshqa xonaga qo\'ying',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _total - DateTime.now().difference(_started);
      setState(() => _left = left.isNegative ? Duration.zero : left);
    });
  }

  @override
  void dispose() {
    _breath.dispose();
    _timer.cancel();
    super.dispose();
  }

  Future<void> _finish(bool resisted) async {
    final store = AppScope.read(context);
    final log = await showSheet<UrgeLog>(
      context,
      _LogSheet(resisted: resisted),
      full: true,
    );
    if (log == null || !mounted) return;
    final before = store.cleanDays;
    store.logUrge(log);
    if (!mounted) return;
    if (resisted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Barakalla! Bu sizning ${store.resistedCount}-g\'alabangiz.',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      await Navigator.of(context).pushReplacement(
        CupertinoPageRoute(
          builder: (_) =>
              _FallScreen(lostDays: before, best: store.bestCleanDays),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final m = _left.inMinutes.toString().padLeft(2, '0');
    final s = (_left.inSeconds % 60).toString().padLeft(2, '0');
    final msg =
        Wisdom.sos[(DateTime.now().difference(_started).inSeconds ~/ 12) %
            Wisdom.sos.length];
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      body: Column(
        children: [
          SizedBox(height: pad.top),
          SizedBox(
            height: 48,
            child: Row(
              children: [
                const SizedBox(width: kPad),
                Pressable(
                  onTap: () => Navigator.of(context).pop(),
                  child: Text(
                    'Yopish',
                    style: T.body.copyWith(color: c.accent),
                  ),
                ),
                const Spacer(),
                Text(
                  '$m:$s',
                  style: T.headline.copyWith(
                    color: c.secondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: kPad),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: kPad + 4),
                  child: Text(
                    'To\'xtang.\nNafas oling.',
                    style: T.largeTitle.copyWith(color: c.label),
                  ),
                ),
                const SizedBox(height: 28),
                Center(
                  child: AnimatedBuilder(
                    animation: _breath,
                    builder: (context, _) {
                      final v = Curves.easeInOut.transform(_breath.value);
                      final inhale = _breath.status == AnimationStatus.forward;
                      return SizedBox(
                        width: 190,
                        height: 190,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 110 + 80 * v,
                              height: 110 + 80 * v,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: c.accentSoft,
                              ),
                            ),
                            Container(
                              width: 92 + 40 * v,
                              height: 92 + 40 * v,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: c.accent.withValues(alpha: 0.18),
                              ),
                            ),
                            Text(
                              inhale ? 'Nafas oling' : 'Chiqaring',
                              style: T.subhead.copyWith(color: c.accent),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: kPad + 12),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: Text(
                      msg,
                      key: ValueKey(msg),
                      textAlign: TextAlign.center,
                      style: T.callout.copyWith(
                        color: c.secondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Section(
                  header: 'Hozir qiling',
                  dividerIndent: kPad + 36,
                  children: List.generate(
                    _steps.length,
                    (i) => Cell(
                      leading: CheckDot(checked: _done.contains(i)),
                      title: _steps[i],
                      strike: _done.contains(i),
                      onTap: () {
                        tick();
                        setState(
                          () => _done.contains(i)
                              ? _done.remove(i)
                              : _done.add(i),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(kPad, 8, kPad, pad.bottom + 8),
            child: Column(
              children: [
                PrimaryButton(
                  label: 'Yengdim, xohish o\'tdi',
                  onTap: () => _finish(true),
                ),
                const SizedBox(height: 4),
                Pressable(
                  onTap: () => _finish(false),
                  child: SizedBox(
                    height: 44,
                    child: Center(
                      child: Text(
                        'Yiqildim',
                        style: T.subhead.copyWith(color: c.secondary),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Qayerda, qanday holatda bo'lganini yozib qo'yish: qo'zg'atuvchilarni bilish uchun.
class _LogSheet extends StatefulWidget {
  const _LogSheet({required this.resisted});
  final bool resisted;
  @override
  State<_LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<_LogSheet> {
  String _place = '';
  String _feeling = '';
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Widget _chips(List<String> items, String value, ValueChanged<String> on) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 24),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items
              .map(
                (e) => Pill(
                  label: e,
                  selected: e == value,
                  onTap: () => setState(() => on(e == value ? '' : e)),
                ),
              )
              .toList(),
        ),
      );

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad, 10),
    child: Text(t, style: T.sectionHeader.copyWith(color: context.c.secondary)),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetBar(
          title: widget.resisted ? 'G\'alaba' : 'Yozib qo\'yamiz',
          onDone: () => Navigator.pop(
            context,
            UrgeLog(
              time: DateTime.now(),
              resisted: widget.resisted,
              place: _place,
              feeling: _feeling,
              note: _note.text.trim(),
            ),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.only(
              top: 8,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 22),
                child: Text(
                  widget.resisted
                      ? 'Qo\'zg\'atuvchini bilish keyingi safar oldini olishga yordam beradi.'
                      : 'O\'zingizni ayblamang. Nima sabab bo\'lganini bilsak, keyingi safar oldini olamiz.',
                  style: T.callout.copyWith(color: c.secondary, height: 1.4),
                ),
              ),
              _label('Qayerda edingiz?'),
              _chips(UrgeLog.places, _place, (v) => _place = v),
              _label('Qanday holatda edingiz?'),
              _chips(UrgeLog.feelings, _feeling, (v) => _feeling = v),
              Section(
                header: 'Izoh',
                children: [
                  FieldCell(controller: _note, hint: 'Ixtiyoriy', maxLines: 4),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FallScreen extends StatelessWidget {
  const _FallScreen({required this.lostDays, required this.best});
  final int lostDays;
  final int best;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.fromLTRB(
          kPad + 4,
          pad.top + 64,
          kPad + 4,
          pad.bottom + 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yiqilish oxiri emas.',
              style: T.largeTitle.copyWith(color: c.label),
            ),
            const SizedBox(height: 16),
            Text(
              'Haqiqiy mag\'lubiyat qaytmaslikdir. Tavba qiling, g\'usl qiling, ikki rakat namoz o\'qing '
              'va hozirdan qaytadan boshlang. Alloh tavba qiluvchilarni yaxshi ko\'radi.',
              style: T.body.copyWith(color: c.secondary, height: 1.45),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                _Stat(value: '$lostDays', label: 'kun ushlab turdingiz'),
                const SizedBox(width: 12),
                _Stat(value: '$best', label: 'eng uzoq natija'),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Bu kunlar yo\'qolmadi: ular sizda bu odatni yengish kuchi borligini ko\'rsatadi.',
              style: T.callout.copyWith(color: c.secondary, height: 1.4),
            ),
            const Spacer(),
            PrimaryButton(
              label: 'Qaytadan boshlayman',
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(kPad),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(kRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: T.number.copyWith(color: c.label, fontSize: 34)),
            const SizedBox(height: 6),
            Text(label, style: T.footnote.copyWith(color: c.secondary)),
          ],
        ),
      ),
    );
  }
}
