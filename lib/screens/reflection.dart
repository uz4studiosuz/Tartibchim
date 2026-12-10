import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';

/// Kechki hisob (muhosaba): 1 daqiqalik sarhisob.
class ReflectionScreen extends StatefulWidget {
  const ReflectionScreen({super.key, required this.date});
  final DateTime date;
  @override
  State<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends State<ReflectionScreen> {
  late final TextEditingController _good;
  late final TextEditingController _thanks;
  late final TextEditingController _improve;
  int _mood = 0;

  @override
  void initState() {
    super.initState();
    final r = AppScope.read(context).peekDay(widget.date)?.reflection;
    _good = TextEditingController(text: r?.good ?? '');
    _thanks = TextEditingController(text: r?.thanks ?? '');
    _improve = TextEditingController(text: r?.improve ?? '');
    _mood = r?.mood ?? 0;
    _social = AppScope.read(context).peekDay(widget.date)?.extras[Extra.social] ?? 0;
  }

  int _social = 0;

  static const _socialOptions = {15: '< 30 d', 45: '~45 d', 75: '1–1.5 s', 120: '2 s', 180: '3 s+'};

  @override
  void dispose() {
    _good.dispose();
    _thanks.dispose();
    _improve.dispose();
    super.dispose();
  }

  void _save() {
    if (_social > 0) AppScope.read(context).setExtra(widget.date, Extra.social, _social);
    AppScope.read(context).saveReflection(
      widget.date,
      Reflection(
        good: _good.text.trim(),
        thanks: _thanks.text.trim(),
        improve: _improve.text.trim(),
        mood: _mood,
      ),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Saqlandi. Ertaga yangi kun.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SubPage(
        title: F.relativeDay(widget.date),
        actions: [
          Pressable(
            onTap: _save,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: c.accent,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                'Saqlash',
                style: T.subhead.copyWith(
                  color: c.onAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad + 4, 4, kPad + 4, 24),
            child: Text(
              'Har kecha bir daqiqa. Kunni hisob-kitob qilgan odam ertangi kunini yaxshiroq quradi.',
              style: T.callout.copyWith(color: c.secondary, height: 1.4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad, 10),
            child: Text(
              'Kayfiyat',
              style: T.sectionHeader.copyWith(color: c.secondary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 26),
            child: Segmented<int>(
              items: {
                for (var i = 0; i < Reflection.moods.length; i++)
                  i + 1: Reflection.moods[i],
              },
              value: _mood,
              onChanged: (v) => setState(() => _mood = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad, 10),
            child: Text(
              'Bugun ijtimoiy tarmoqlarda qancha vaqt?',
              style: T.sectionHeader.copyWith(color: c.secondary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 8),
            child: Segmented<int>(
              items: _socialOptions,
              value: _social,
              onChanged: (v) => setState(() => _social = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad, 26),
            child: Text(
              _social > AppScope.read(context).settings.socialLimit
                  ? 'Limitingiz ${AppScope.read(context).settings.socialLimit} daqiqa. Ertaga kamroq bo\'lsin.'
                  : 'Taxminiy javob yetarli. Telefon sozlamalaridagi «Raqamli farovonlik» aniq vaqtni ko\'rsatadi.',
              style: T.footnote.copyWith(
                color: _social > AppScope.read(context).settings.socialLimit ? c.danger : c.secondary,
              ),
            ),
          ),
          Section(
            header: 'Bugun nima yaxshi bo\'ldi?',
            children: [
              FieldCell(
                controller: _good,
                hint: 'Kichik bo\'lsa ham yozing',
                maxLines: 5,
              ),
            ],
          ),
          Section(
            header: 'Nima uchun shukr qilaman?',
            children: [
              FieldCell(
                controller: _thanks,
                hint: 'Alhamdulillah...',
                maxLines: 5,
              ),
            ],
          ),
          Section(
            header: 'Ertaga nimani yaxshilayman?',
            children: [
              FieldCell(
                controller: _improve,
                hint: 'Bitta aniq narsa',
                maxLines: 5,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
