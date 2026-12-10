import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/store.dart';
import '../services/alarm.dart';

/// Kun tartibi sahifasidagi budilnik bo'limi.
class AlarmSection extends StatefulWidget {
  const AlarmSection({super.key});
  @override
  State<AlarmSection> createState() => _AlarmSectionState();
}

class _AlarmSectionState extends State<AlarmSection> with WidgetsBindingObserver {
  AlarmStatus _st = AlarmStatus();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final st = await AlarmBridge.status();
    if (mounted) setState(() => _st = st);
  }

  Future<void> _apply(AppStore store, void Function(Settings s) f) async {
    store.updateSettings(f);
    await AlarmBridge.sync(store);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final s = store.settings;
    final c = context.c;
    final next = _st.next == 0 ? null : DateTime.fromMillisecondsSinceEpoch(_st.next);

    return Section(
      header: 'Budilnik',
      footer: !_st.available
          ? 'Budilnik faqat Android telefonda ishlaydi.'
          : s.alarmOn
              ? '${next == null ? '' : 'Keyingi: ${F.shortDate(next)}, ${F.time(next)}. '}'
                  'O\'chirish uchun ${s.alarmReps} marta o\'tirib-turish kerak. Kamera tizzangizni kuzatib sanaydi; '
                  'budilnik ekranida qo\'lda sensor rejimiga o\'tish mumkin. Vaqt «Kun tartibi»dagi «Turish» vaqtidan olinadi.'
              : 'Turish vaqtida chaladi va siz o\'tirib-turmaguningizcha o\'chmaydi. Uyqu darhol qochadi.',
      dividerIndent: kPad + 38,
      children: [
        Cell(
          leading: Glyph(Icons.alarm_on_rounded, color: s.alarmOn ? c.accent : c.secondary),
          title: 'O\'tirib-turib o\'chadigan budilnik',
          trailing: Switch(
            value: s.alarmOn,
            onChanged: (v) async {
              await _apply(store, (x) => x.alarmOn = v);
              if (v && s.alarmMode != 'sensor' && !_st.camera) await AlarmBridge.requestCamera();
            },
          ),
        ),
        if (s.alarmOn) ...[
          Cell(
            leading: const Glyph(Icons.accessibility_new_rounded),
            title: 'O\'tirib-turish soni',
            value: '${s.alarmReps} marta',
            chevron: true,
            onTap: () async {
              const opts = [5, 10, 15, 20, 30];
              final i = await showActions(
                context,
                title: 'Necha marta o\'tirib-turish kerak?',
                actions: opts.map((o) => ('$o marta', false)).toList(),
              );
              if (i != null) await _apply(store, (x) => x.alarmReps = opts[i]);
            },
          ),
          Padding(
            padding: const EdgeInsets.all(kPad),
            child: Segmented<String>(
              items: const {'camera': 'Kamera', 'sensor': 'Sensor'},
              value: s.alarmMode,
              onChanged: (v) async {
                await _apply(store, (x) => x.alarmMode = v);
                if (v != 'sensor' && !_st.camera) await AlarmBridge.requestCamera();
              },
            ),
          ),
          if (s.alarmMode != 'sensor' && !_st.camera)
            Cell(
              leading: Glyph(Icons.photo_camera_outlined, color: c.danger),
              title: 'Kamera ruxsati kerak',
              subtitle: 'Ruxsat bo\'lmasa, sensor bilan sanaladi',
              chevron: true,
              onTap: AlarmBridge.requestCamera,
            ),
          if (!_st.fullScreen)
            Cell(
              leading: Glyph(Icons.fullscreen_rounded, color: c.danger),
              title: 'To\'liq ekran ruxsati',
              subtitle: 'Qulflangan ekranda budilnik ochilishi uchun',
              chevron: true,
              onTap: AlarmBridge.openFullScreen,
            ),
          if (_st.xiaomi)
            Cell(
              leading: const Glyph(Icons.rocket_launch_outlined),
              title: 'Avtoishga tushirish (Xiaomi)',
              subtitle: 'Tartibchim uchun yoqing, aks holda budilnik chalmasligi mumkin',
              chevron: true,
              onTap: AlarmBridge.openAutostart,
            ),
        ],
        Cell(
          leading: Icon(Icons.play_circle_outline_rounded, color: c.accent, size: 24),
          title: 'Sinab ko\'rish',
          titleColor: c.accent,
          onTap: () async {
            if (!_st.available) {
              toast(context, 'Budilnik faqat Android telefonda ishlaydi');
              return;
            }
            await AlarmBridge.sync(store, force: true);
            await AlarmBridge.test();
          },
        ),
      ],
    );
  }
}

Future<void> openAlarm(BuildContext context) => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SubPage(
          title: 'Budilnik',
          children: [AlarmSection(), SizedBox(height: 30)],
        ),
      ),
    );
