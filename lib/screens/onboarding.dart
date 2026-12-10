import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../data/cities.dart';
import '../data/store.dart';
import '../services/notify.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final _name = TextEditingController();
  String _city = 'tashkent';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final store = AppScope.read(context);
    await Notify.requestPermission();
    store.updateSettings((s) {
      s.name = _name.text.trim();
      s.cityId = _city;
      s.onboarded = true;
    }, reschedule: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, pad.top + 56, 0, pad.bottom + 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPad + 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tartibchim',
                    style: T.largeTitle.copyWith(color: c.label, fontSize: 38),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Kunni namoz vaqtlariga tayangan holda tartiblash, odatlarni mustahkamlash, '
                    'nafs bilan kurashish va pulni nazorat qilish uchun.',
                    style: T.body.copyWith(color: c.secondary, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            const _Point(
              Icons.schedule_rounded,
              'Kun namozga tayanadi',
              'Har bir vaqt uchun kichik, aniq qadamlar.',
            ),
            const _Point(
              Icons.trending_up_rounded,
              'Kichikdan boshlang',
              'Bir kun o\'tkazib yuborish mumkin. Ikki kun ketma-ket emas.',
            ),
            const _Point(
              Icons.lock_outline_rounded,
              'Faqat sizniki',
              'Barcha yozuvlar faqat shu telefonda saqlanadi.',
            ),
            const SizedBox(height: 24),
            Section(
              header: 'Ismingiz',
              children: [
                FieldCell(
                  controller: _name,
                  hint: 'Masalan, Aziz',
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
            Section(
              header: 'Shahar',
              footer:
                  'Namoz vaqtlari shu shahar bo\'yicha internetsiz hisoblanadi.',
              children: [
                Cell(
                  title: City.byId(_city).name,
                  leading: const Glyph(Icons.place_outlined),
                  chevron: true,
                  onTap: () async {
                    final r = await pickCity(context, _city);
                    if (r != null) setState(() => _city = r);
                  },
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPad),
              child: PrimaryButton(label: 'Boshlash', onTap: _start),
            ),
          ],
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.title, this.text);
  final IconData icon;
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c.accent, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: T.headline.copyWith(color: c.label)),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: T.callout.copyWith(color: c.secondary, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<String?> pickCity(BuildContext context, String current) {
  return showSheet<String>(
    context,
    Builder(
      builder: (ctx) {
        final c = ctx.c;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetBar(title: 'Shahar', showDone: false),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(ctx).bottom + 16,
                ),
                children: [
                  Section(
                    children: City.all
                        .map(
                          (e) => Cell(
                            title: e.name,
                            trailing: e.id == current
                                ? Icon(
                                    Icons.check_rounded,
                                    color: c.accent,
                                    size: 20,
                                  )
                                : null,
                            onTap: () => Navigator.pop(ctx, e.id),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
    full: true,
  );
}
