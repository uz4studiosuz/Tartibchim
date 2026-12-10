import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/store.dart';
import '../services/system.dart';
import 'day_cards.dart';

Future<void> openBlocker(BuildContext context) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const BlockerScreen()));

/// Ilovalarni bloklash: Instagram, YouTube, Telegram, brauzerlar...
class BlockerScreen extends StatefulWidget {
  const BlockerScreen({super.key});
  @override
  State<BlockerScreen> createState() => _BlockerScreenState();
}

class _BlockerScreenState extends State<BlockerScreen> with WidgetsBindingObserver {
  BlockStatus _s = BlockStatus();
  List<AppInfo> _apps = [];
  Set<String> _sel = {};
  bool _loading = true;
  bool _showAll = false;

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
    final s = await SystemBridge.status();
    final apps = _apps.isEmpty ? await SystemBridge.apps() : _apps;
    if (!mounted) return;
    setState(() {
      _s = s;
      _apps = apps;
      _sel = {...s.apps};
      _loading = false;
    });
  }

  bool get _locked => _s.lockedUntil != null;

  Future<void> _save(BlockStatus n) async {
    final err = await SystemBridge.save(n);
    if (err != null && mounted) toast(context, err);
    await _load();
  }

  void _toggle(String pkg) {
    if (_locked && _s.apps.contains(pkg)) {
      toast(context, 'Qulf tugaguncha bu ilovani ochib bo\'lmaydi');
      return;
    }
    tick();
    final next = {..._sel};
    next.contains(pkg) ? next.remove(pkg) : next.add(pkg);
    setState(() => _sel = next);
    _save(_s.copyWith(apps: next, enabled: next.isEmpty ? _s.enabled : true));
  }

  static const _minuteOptions = [10, 15, 20, 30, 45, 60, 90, 120];

  String _label(String pkg) {
    for (final a in _apps) {
      if (a.pkg == pkg) return a.label;
    }
    return SystemBridge.suggested[pkg] ?? pkg;
  }

  Future<int?> _askMinutes(String title) async {
    final i = await showActions(
      context,
      title: title,
      actions: [..._minuteOptions.map((m) => ('$m daqiqa', false)), ('Boshqa vaqt kiritish...', false)],
    );
    if (i == null || !mounted) return null;
    if (i < _minuteOptions.length) return _minuteOptions[i];
    final v = await askText(context, title: 'Necha daqiqa?', hint: 'Masalan: 25');
    final m = int.tryParse((v ?? '').replaceAll(RegExp(r'\D'), ''));
    if (m == null || m < 1 || m > 1440) {
      if (v != null && mounted) toast(context, 'Daqiqani 1 dan 1440 gacha kiriting');
      return null;
    }
    return m;
  }

  Future<void> _addLimit() async {
    if (!_s.serviceOn) {
      toast(context, 'Limit ishlashi uchun avval himoya xizmatini yoqing');
      return;
    }
    final candidates = _apps.where((a) => !_s.limits.containsKey(a.pkg)).toList();
    if (candidates.isEmpty) {
      toast(context, 'Limit qo\'yiladigan ilova topilmadi');
      return;
    }
    final picked = await Navigator.of(context).push<AppInfo>(
      CupertinoPageRoute(builder: (_) => _AppPicker(apps: candidates)),
    );
    if (picked == null || !mounted) return;
    final m = await _askMinutes('${picked.label}: kuniga necha daqiqa?');
    if (m == null) return;
    await _save(_s.copyWith(limits: {..._s.limits, picked.pkg: m}));
  }

  Future<void> _editLimit(String pkg, int current) async {
    final i = await showActions(
      context,
      title: _label(pkg),
      actions: const [('Limitni o\'zgartirish', false), ('Limitni olib tashlash', true)],
    );
    if (i == null || !mounted) return;
    if (i == 1) {
      if (_locked) {
        toast(context, 'Qulf vaqtida limitni olib bo\'lmaydi');
        return;
      }
      final next = {..._s.limits}..remove(pkg);
      await _save(_s.copyWith(limits: next));
      return;
    }
    final m = await _askMinutes('${_label(pkg)}: kuniga necha daqiqa?');
    if (m == null) return;
    if (_locked && m > current) {
      if (mounted) toast(context, 'Qulf vaqtida limitni oshirib bo\'lmaydi');
      return;
    }
    await _save(_s.copyWith(limits: {..._s.limits, pkg: m}));
  }

  Future<void> _lock() async {
    if (_sel.isEmpty) {
      toast(context, 'Avval bloklanadigan ilovalarni tanlang');
      return;
    }
    if (!_s.serviceOn) {
      toast(context, 'Avval himoya xizmatini yoqing');
      return;
    }
    const labels = ['1 soat', '3 soat', '12 soat', '1 kun', '3 kun', '7 kun', '30 kun', '90 kun'];
    const spans = [
      Duration(hours: 1),
      Duration(hours: 3),
      Duration(hours: 12),
      Duration(days: 1),
      Duration(days: 3),
      Duration(days: 7),
      Duration(days: 30),
      Duration(days: 90),
    ];
    final i = await showActions(
      context,
      title: _locked ? 'Qulfni uzaytirish' : 'Qancha muddatga qulflaysiz?',
      actions: [...labels.map((d) => (d, false)), ('Boshqa muddat (soat)...', false)],
    );
    if (i == null || !mounted) return;
    Duration span;
    String label;
    if (i == labels.length) {
      final v = await askText(context, title: 'Necha soatga?', hint: 'Masalan: 6');
      final h = int.tryParse((v ?? '').replaceAll(RegExp(r'\D'), ''));
      if (h == null || h < 1 || h > 24 * 365 || !mounted) return;
      span = Duration(hours: h);
      label = '$h soat';
    } else {
      span = spans[i];
      label = labels[i];
    }
    final base = _locked ? _s.lockedUntil! : DateTime.now();
    final until = base.add(span);
    final names = (_sel.map(_label).toList()..sort()).join(', ');
    final ok = await confirmAction(
      context,
      title: '$label muddatga qulflansinmi?',
      message: 'Qulflanadi: $names\n'
          '${F.shortDate(until)}, ${F.time(until)} gacha:\n'
          '• bu ilovalar umuman ochilmaydi;\n'
          '• ro\'yxatdan ilova olib tashlab, bloklashni o\'chirib bo\'lmaydi;\n'
          '• sozlamalarda Tartibchim himoyasini o\'chirish va ilovani o\'chirish sahifalari yopiladi.\n\n'
          'Siz o\'zingiz so\'rasangiz ham ochilmaydi.',
      action: span.inDays >= 7 ? 'Davom etish' : 'Qulflash',
    );
    if (!ok || !mounted) return;
    if (span.inDays >= 7) {
      final sure = await confirmAction(
        context,
        title: 'Aniq ishonchingiz komilmi?',
        message: '$label davomida bekor qilishning hech qanday yo\'li bo\'lmaydi. Birinchi marta bo\'lsa, 1 kunlik qulfdan boshlash yaxshiroq.',
        action: 'Ha, qulflayman',
      );
      if (!sure || !mounted) return;
    }
    await _save(_s.copyWith(apps: _sel, enabled: true, until: until.millisecondsSinceEpoch));
    if (mounted) toast(context, 'Qulflandi. Alloh sabr bersin!');
  }

  Future<Set<String>?> _pickMany(String title, Set<String> initial, {String? note}) =>
      Navigator.of(context).push<Set<String>>(
        CupertinoPageRoute(builder: (_) => _MultiPicker(title: title, apps: _apps, initial: initial, note: note)),
      );

  /// Bir bosishda: tungi bloklash (yotishdan 30 daqiqa oldin – turishgacha), Telegram yumshoq.
  Future<void> _recommended() async {
    final store = AppScope.of(context);
    final installed = _apps.map((a) => a.pkg).toSet();
    final night = SystemBridge.suggested.keys.where(installed.contains).toSet();
    final soft = SystemBridge.workApps.where(installed.contains).toSet();
    final from = (store.effectiveBed - 30) % 1440;
    final to = store.settings.wakeMin;
    final ok = await confirmAction(
      context,
      title: 'Tavsiya etilgan sozlama',
      message: '• Har kecha ${hm(from)} dan ${hm(to)} gacha ijtimoiy tarmoq va brauzerlar yopiladi.\n'
          '• Telegram kerak bo\'lsa: 15 soniya kutib, 5 daqiqaga ochiladi (kechasi 3 marta).\n'
          '• Kunduzi hamma narsa odatdagidek ishlaydi.',
      action: 'Yoqish',
    );
    if (!ok || !mounted) return;
    await _save(_s.copyWith(
      schedOn: true,
      schedFrom: from,
      schedTo: to,
      schedApps: {..._s.schedApps, ...night},
      softApps: _locked ? _s.softApps : {..._s.softApps, ...soft},
    ));
    if (mounted) toast(context, 'Tungi bloklash yoqildi');
  }

  Future<void> _setNightTime(bool from) async {
    final v = await pickTime(context, from ? _s.schedFrom : _s.schedTo);
    if (v == null || !mounted) return;
    await _save(from ? _s.copyWith(schedFrom: v) : _s.copyWith(schedTo: v));
  }

  String _left(DateTime u) {
    final d = u.difference(DateTime.now());
    if (d.inDays > 0) return '${d.inDays} kun ${d.inHours % 24} soat';
    if (d.inHours > 0) return '${d.inHours} soat ${d.inMinutes % 60} daqiqa';
    return '${d.inMinutes} daqiqa';
  }

  Widget _appCell(AppInfo a) {
    final c = context.c;
    final on = _sel.contains(a.pkg);
    final fixed = _locked && _s.apps.contains(a.pkg);
    return Cell(
      leading: Glyph(on ? Icons.block_rounded : Icons.apps_rounded, color: on ? c.danger : c.secondary),
      title: a.label,
      subtitle: fixed ? 'Qulflangan' : null,
      trailing: fixed ? Icon(Icons.lock_rounded, size: 20, color: c.danger) : CheckDot(checked: on),
      onTap: () => _toggle(a.pkg),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final suggested = _apps.where((a) => SystemBridge.suggested.containsKey(a.pkg)).toList();
    final others = _apps.where((a) => !SystemBridge.suggested.containsKey(a.pkg)).toList();
    final lockedUntil = _s.lockedUntil;

    return SubPage(
      title: 'Ilovalarni bloklash',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 20),
          child: Text(
            'Iroda charchaydi, to\'siq charchamaydi. Tanlangan ilova ochilishi bilan Tartibchim uni yopib, bosh ekranga qaytaradi.',
            style: T.callout.copyWith(color: c.secondary, height: 1.4),
          ),
        ),
        if (_loading)
          const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (!_s.available)
          Section(children: [const EmptyNote('Bloklash faqat Android telefonda ishlaydi.')])
        else ...[
          Section(
            header: 'Himoya xizmati',
            footer: _s.serviceOn
                ? 'Xizmat faqat qaysi ilova ochilganini tekshiradi. Hech narsa internetga yuborilmaydi.'
                : (_s.sdk >= 33
                    ? 'Android 13+ da Play Market\'dan tashqari o\'rnatilgan ilovalar uchun avval 1-qadam kerak. '
                        'Agar «Cheklangan sozlamalar» menyusi chiqmasa, darhol 2-qadamga o\'ting, keyin qaytib 1-qadamni qiling.'
                    : 'Maxsus imkoniyatlar ro\'yxatidan «Tartibchim himoya» ni toping va yoqing.'),
            dividerIndent: kPad + 38,
            children: [
              if (_s.serviceOn)
                Cell(
                  leading: Glyph(Icons.verified_user_rounded, color: c.accent),
                  title: 'Xizmat yoqilgan',
                  value: 'Bugun ${_s.today} marta',
                )
              else ...[
                if (_s.sdk >= 33)
                  Cell(
                    leading: const Glyph(Icons.looks_one_outlined),
                    title: 'Cheklangan sozlamalarga ruxsat',
                    subtitle: 'Ilova haqida → ⋮ (yuqori o\'ng) → «Cheklangan sozlamalarga ruxsat berish»',
                    chevron: true,
                    onTap: SystemBridge.openAppInfo,
                  ),
                Cell(
                  leading: Glyph(_s.sdk >= 33 ? Icons.looks_two_outlined : Icons.looks_one_outlined),
                  title: 'Maxsus imkoniyatlarda yoqish',
                  subtitle: 'Yuklab olingan ilovalar → «Tartibchim himoya» → Yoqish',
                  chevron: true,
                  onTap: SystemBridge.openAccessibility,
                ),
              ],
              if (!_s.battery)
                Cell(
                  leading: const Glyph(Icons.battery_saver_outlined),
                  title: 'Batareya cheklovini olib tashlash',
                  subtitle: 'Eslatmalar va himoya fonda to\'xtab qolmasligi uchun',
                  chevron: true,
                  onTap: SystemBridge.requestBattery,
                ),
            ],
          ),
          Section(
            header: 'Holat',
            footer: lockedUntil == null
                ? 'Qulf — eng kuchli rejim: muddat tugaguncha o\'zingiz ham bloklashni bekor qila olmaysiz.'
                : null,
            dividerIndent: kPad + 38,
            children: [
              Cell(
                leading: Glyph(Icons.shield_outlined, color: _s.active ? c.accent : c.secondary),
                title: 'Bloklash',
                subtitle: '${_sel.length} ta ilova tanlangan',
                trailing: Switch(
                  value: _s.enabled || lockedUntil != null,
                  onChanged: lockedUntil != null
                      ? null
                      : (v) {
                          if (v && !_s.serviceOn) toast(context, 'Bloklash ishlashi uchun himoya xizmatini yoqing');
                          _save(_s.copyWith(enabled: v));
                        },
                ),
              ),
              if (lockedUntil != null)
                Cell(
                  leading: Glyph(Icons.lock_clock_outlined, color: c.danger),
                  title: 'Qulflangan',
                  subtitle: '${F.shortDate(lockedUntil)}, ${F.time(lockedUntil)} gacha · ${_left(lockedUntil)} qoldi',
                ),
              Cell(
                leading: Icon(lockedUntil == null ? Icons.lock_outline_rounded : Icons.more_time_rounded, color: c.danger, size: 22),
                title: lockedUntil == null ? 'Qulflash (ochib bo\'lmaydigan)' : 'Qulfni uzaytirish',
                titleColor: c.danger,
                onTap: _lock,
              ),
              if (_s.total > 0)
                Cell(
                  leading: const Glyph(Icons.insights_rounded),
                  title: 'Jami to\'xtatilgan',
                  value: '${_s.total} marta',
                ),
            ],
          ),
          if (!_s.schedOn && _s.schedApps.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 22),
              child: PrimaryButton(label: 'Tavsiya etilgan sozlamani yoqish', onTap: _recommended),
            ),
          Section(
            header: 'Tungi bloklash',
            footer: 'Har kecha shu vaqtda tanlangan ilovalar o\'zi yopiladi, ertalab o\'zi ochiladi. '
                'Yotoqda telefon — nafs uchun ochiq eshik.',
            dividerIndent: kPad + 38,
            children: [
              Cell(
                leading: Glyph(Icons.nights_stay_outlined, color: _s.schedOn ? c.accent : c.secondary),
                title: 'Tungi bloklash',
                trailing: Switch(
                  value: _s.schedOn,
                  onChanged: (v) {
                    if (v && !_s.serviceOn) toast(context, 'Ishlashi uchun himoya xizmatini yoqing');
                    _save(_s.copyWith(schedOn: v));
                  },
                ),
              ),
              Cell(
                leading: const Glyph(Icons.bedtime_outlined),
                title: 'Boshlanishi',
                value: hm(_s.schedFrom),
                chevron: true,
                onTap: () => _setNightTime(true),
              ),
              Cell(
                leading: const Glyph(Icons.wb_sunny_outlined),
                title: 'Tugashi',
                value: hm(_s.schedTo),
                chevron: true,
                onTap: () => _setNightTime(false),
              ),
              Cell(
                leading: const Glyph(Icons.apps_rounded),
                title: 'Tunda yopiladigan ilovalar',
                value: '${_s.schedApps.length} ta',
                chevron: true,
                onTap: () async {
                  final r = await _pickMany('Tunda yopiladi', _s.schedApps);
                  if (r != null) await _save(_s.copyWith(schedApps: r));
                },
              ),
            ],
          ),
          Section(
            header: 'Yumshoq ochish',
            footer: 'Ish uchun kerak ilovalar (masalan, Telegram). Bloklanganda 15 soniya kutib, 5 daqiqaga ochish mumkin — '
                'kechasi ko\'pi bilan 3 marta. Qulf vaqtida bu ro\'yxatga qo\'shib bo\'lmaydi.',
            dividerIndent: kPad + 38,
            children: [
              Cell(
                leading: const Glyph(Icons.lock_open_rounded),
                title: 'Yumshoq ilovalar',
                value: _s.softApps.isEmpty ? 'Yo\'q' : (_s.softApps.map(_label).toList()..sort()).join(', '),
                chevron: true,
                onTap: () async {
                  final r = await _pickMany('Yumshoq ochiladi', _s.softApps,
                      note: 'Bu ilovalar bloklansa ham, kutib 5 daqiqaga ochish mumkin.');
                  if (r != null) await _save(_s.copyWith(softApps: r));
                },
              ),
            ],
          ),
          Section(
            header: 'Kunlik vaqt limiti',
            footer: 'Masalan, Instagram kuniga 30 daqiqa. Limit tugagach ilova kun oxirigacha yopiladi. '
                'Vaqt ilova ekranda ochiq turgan paytda sanaladi.',
            dividerIndent: kPad + 38,
            children: [
              for (final e in _s.limits.entries)
                Cell(
                  leading: Glyph(
                    Icons.timer_outlined,
                    color: (_s.usage[e.key] ?? 0) >= e.value * 60 ? c.danger : c.secondary,
                  ),
                  title: _label(e.key),
                  subtitle: (_s.usage[e.key] ?? 0) >= e.value * 60 ? 'Limit tugadi' : null,
                  value: '${((_s.usage[e.key] ?? 0) / 60).floor()} / ${e.value} daq',
                  chevron: true,
                  onTap: () => _editLimit(e.key, e.value),
                ),
              Cell(
                leading: Icon(Icons.add_circle_rounded, color: c.accent, size: 24),
                title: 'Limit qo\'shish',
                titleColor: c.accent,
                onTap: _addLimit,
              ),
            ],
          ),
          Section(
            header: 'Doimiy bloklash: chalg\'ituvchi ilovalar',
            footer: suggested.isEmpty ? 'Telefoningizda bunday ilovalar topilmadi.' : 'Brauzerni ham yoping: aks holda saytlar orqali kiriladi.',
            dividerIndent: kPad + 38,
            children: suggested.map(_appCell).toList(),
          ),
          Section(
            header: 'Boshqa ilovalar',
            dividerIndent: kPad + 38,
            children: [
              ...(_showAll ? others : others.where((a) => _sel.contains(a.pkg))).map(_appCell),
              Cell(
                title: _showAll ? 'Yashirish' : 'Barcha ilovalarni ko\'rsatish (${others.length})',
                titleColor: c.accent,
                onTap: () => setState(() => _showAll = !_showAll),
              ),
            ],
          ),
        ],
        const SizedBox(height: 30),
      ],
    );
  }
}

/// Telefondagi har qanday ilovani qidirib tanlash.
class _AppPicker extends StatefulWidget {
  const _AppPicker({required this.apps});
  final List<AppInfo> apps;
  @override
  State<_AppPicker> createState() => _AppPickerState();
}

class _AppPickerState extends State<_AppPicker> {
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _q.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final all = widget.apps.where((a) => q.isEmpty || a.label.toLowerCase().contains(q)).toList();
    final top = q.isEmpty ? all.where((a) => SystemBridge.suggested.containsKey(a.pkg)).toList() : <AppInfo>[];
    final rest = q.isEmpty ? all.where((a) => !SystemBridge.suggested.containsKey(a.pkg)).toList() : all;

    Widget cell(AppInfo a) => Cell(
          leading: const Glyph(Icons.apps_rounded),
          title: a.label,
          chevron: true,
          onTap: () => Navigator.of(context).pop(a),
        );

    return SubPage(
      title: 'Ilovani tanlang',
      children: [
        Section(children: [FieldCell(controller: _q, hint: 'Ilovani qidirish')]),
        if (top.isNotEmpty)
          Section(header: 'Ko\'p ishlatiladigan', dividerIndent: kPad + 38, children: top.map(cell).toList()),
        Section(
          header: top.isEmpty ? null : 'Barcha ilovalar',
          dividerIndent: kPad + 38,
          children: rest.isEmpty ? [EmptyNote('Hech narsa topilmadi')] : rest.map(cell).toList(),
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}

/// Bir nechta ilovani belgilash.
class _MultiPicker extends StatefulWidget {
  const _MultiPicker({required this.title, required this.apps, required this.initial, this.note});
  final String title;
  final List<AppInfo> apps;
  final Set<String> initial;
  final String? note;
  @override
  State<_MultiPicker> createState() => _MultiPickerState();
}

class _MultiPickerState extends State<_MultiPicker> {
  final _q = TextEditingController();
  late final Set<String> _sel = {...widget.initial};

  @override
  void initState() {
    super.initState();
    _q.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = _q.text.trim().toLowerCase();
    bool top(AppInfo a) => SystemBridge.suggested.containsKey(a.pkg) || widget.initial.contains(a.pkg);
    final all = widget.apps.where((a) => q.isEmpty || a.label.toLowerCase().contains(q)).toList()
      ..sort((a, b) => (top(a) ? 0 : 1).compareTo(top(b) ? 0 : 1));

    return SubPage(
      title: widget.title,
      children: [
        if (widget.note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 14),
            child: Text(widget.note!, style: T.callout.copyWith(color: c.secondary, height: 1.4)),
          ),
        Section(children: [FieldCell(controller: _q, hint: 'Ilovani qidirish')]),
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 18),
          child: PrimaryButton(
            label: 'Saqlash (${_sel.length} ta)',
            onTap: () => Navigator.of(context).pop(_sel),
          ),
        ),
        Section(
          dividerIndent: kPad + 38,
          children: all.isEmpty
              ? [EmptyNote('Hech narsa topilmadi')]
              : all
                  .map((a) => Cell(
                        leading: const Glyph(Icons.apps_rounded),
                        title: a.label,
                        trailing: CheckDot(checked: _sel.contains(a.pkg)),
                        onTap: () {
                          tick();
                          setState(() => _sel.contains(a.pkg) ? _sel.remove(a.pkg) : _sel.add(a.pkg));
                        },
                      ))
                  .toList(),
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}
