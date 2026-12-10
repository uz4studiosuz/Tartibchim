import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';

int _parse(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Jamg'arma va qarz maqsadlari.
class GoalsSection extends StatelessWidget {
  const GoalsSection({super.key});

  Future<void> _menu(BuildContext context, Goal g) async {
    final store = AppScope.read(context);
    final i = await showActions(context, title: g.title, actions: [
      (g.debt ? 'Qaytarilgan summani qo\'shish' : 'Pul qo\'shish', false),
      ('Tahrirlash', false),
      ('O\'chirish', true),
    ]);
    if (!context.mounted) return;
    switch (i) {
      case 0:
        final v = await askText(context, title: g.debt ? 'Qancha qaytardingiz?' : 'Qancha qo\'shasiz?', hint: 'So\'mda');
        final n = v == null ? 0 : _parse(v);
        if (n > 0) {
          store.addToGoal(g, n);
          if (context.mounted && g.saved >= g.target) {
            toast(context, g.debt ? 'Alhamdulillah, qarz to\'liq uzildi!' : 'Barakalla, maqsadga yetdingiz!');
          }
        }
      case 1:
        await editGoal(context, g);
      case 2:
        final ok = await confirmAction(context, title: '«${g.title}» o\'chirilsinmi?', action: 'O\'chirish');
        if (ok) store.removeGoal(g);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    return Section(
      header: 'Maqsadlar',
      footer: store.goals.isEmpty ? 'Jamg\'arma maqsadi yoki qaytarilishi kerak bo\'lgan qarz.' : null,
      dividerIndent: kPad + 38,
      children: [
        for (final g in store.goals)
          Pressable(
            onTap: () => _menu(context, g),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 12),
              child: Row(
                children: [
                  Glyph(g.debt ? Icons.swap_horiz_rounded : Icons.savings_outlined,
                      color: g.progress >= 1 ? c.accent : c.secondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(child: Text(g.title, style: T.body.copyWith(color: c.label))),
                          Text('${(g.progress * 100).round()}%', style: T.subhead.copyWith(
                            color: g.progress >= 1 ? c.accent : c.secondary,
                          )),
                        ]),
                        const SizedBox(height: 8),
                        ProgressLine(value: g.progress, height: 5),
                        const SizedBox(height: 6),
                        Text(
                          g.debt
                              ? '${F.money(g.saved)} qaytarildi · ${F.money((g.target - g.saved).clamp(0, g.target))} qoldi'
                              : '${F.money(g.saved)} / ${F.money(g.target)} so\'m',
                          style: T.footnote.copyWith(color: c.secondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Cell(
          leading: Icon(Icons.add_circle_rounded, color: c.accent, size: 24),
          title: 'Maqsad qo\'shish',
          titleColor: c.accent,
          onTap: () => editGoal(context, null),
        ),
      ],
    );
  }
}

Future<void> editGoal(BuildContext context, Goal? g) => showSheet(context, _GoalEditor(goal: g), full: true);

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({this.goal});
  final Goal? goal;
  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late bool _debt = widget.goal?.debt ?? false;
  late final _title = TextEditingController(text: widget.goal?.title ?? '')..addListener(() => setState(() {}));
  late final _target = TextEditingController(text: widget.goal == null ? '' : '${widget.goal!.target}')
    ..addListener(() => setState(() {}));
  late final _saved = TextEditingController(text: widget.goal == null ? '' : '${widget.goal!.saved}');

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  bool get _valid => _title.text.trim().isNotEmpty && _parse(_target.text) > 0;

  void _save() {
    AppScope.read(context).upsertGoal(Goal(
      id: widget.goal?.id ?? newId(),
      title: _title.text.trim(),
      target: _parse(_target.text),
      saved: _parse(_saved.text),
      debt: _debt,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetBar(title: widget.goal == null ? 'Yangi maqsad' : 'Maqsad', onDone: _valid ? _save : null),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.only(top: 8, bottom: MediaQuery.paddingOf(context).bottom + 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 20),
                child: Segmented<bool>(
                  items: const {false: 'Jamg\'arma', true: 'Qarz'},
                  value: _debt,
                  onChanged: (v) => setState(() => _debt = v),
                ),
              ),
              Section(children: [
                FieldCell(
                  controller: _title,
                  autofocus: widget.goal == null,
                  hint: _debt ? 'Kimga yoki nima uchun qarz' : 'Masalan: Favqulodda zaxira',
                ),
              ]),
              Section(
                header: _debt ? 'Qarz summasi' : 'Maqsad summasi',
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: kPad, vertical: 4),
                    child: TextField(
                      controller: _target,
                      keyboardType: TextInputType.number,
                      inputFormatters: digits,
                      style: T.title.copyWith(color: context.c.label),
                      decoration: const InputDecoration(hintText: '0', border: InputBorder.none, suffixText: 'so\'m'),
                    ),
                  ),
                ],
              ),
              Section(
                header: _debt ? 'Allaqachon qaytarilgan' : 'Hozir yig\'ilgan',
                footer: _debt
                    ? 'Qarz — omonat. Har oy oz bo\'lsa ham qaytarib boring.'
                    : 'Tavsiya: avval 3 oylik xarajatga teng favqulodda zaxira yig\'ing.',
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: kPad, vertical: 4),
                    child: TextField(
                      controller: _saved,
                      keyboardType: TextInputType.number,
                      inputFormatters: digits,
                      style: T.title.copyWith(color: context.c.label),
                      decoration: const InputDecoration(hintText: '0', border: InputBorder.none, suffixText: 'so\'m'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
