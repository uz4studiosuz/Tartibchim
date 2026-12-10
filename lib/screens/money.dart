import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/models.dart';
import '../data/store.dart';
import 'goals.dart';

class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});
  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  bool get _isCurrent {
    final n = DateTime.now();
    return _month.year == n.year && _month.month == n.month;
  }

  void _shift(int d) =>
      setState(() => _month = DateTime(_month.year, _month.month + d));

  Future<void> _setLimit(Category cat) async {
    final store = AppScope.read(context);
    final cur = store.limits[cat.id];
    final v = await askText(
      context,
      title: '${cat.label}: oylik limit',
      initial: cur == null ? '' : '$cur',
      hint: 'So\'mda, 0 = limitsiz',
    );
    if (v == null) return;
    store.setLimit(cat.id, int.tryParse(v.replaceAll(RegExp(r'\D'), '')) ?? 0);
  }

  Future<void> _txnMenu(Txn t) async {
    final store = AppScope.read(context);
    final i = await showActions(
      context,
      actions: [('Tahrirlash', false), ('O\'chirish', true)],
    );
    if (!mounted) return;
    if (i == 0) editTxn(context, t);
    if (i == 1) store.removeTxn(t);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final list = store.monthTxns(_month);
    final income = list
        .where((t) => t.income)
        .fold<int>(0, (s, t) => s + t.amount);
    final expense = list
        .where((t) => !t.income)
        .fold<int>(0, (s, t) => s + t.amount);

    // Kategoriya bo'yicha chiqim
    final byCat = <String, int>{};
    for (final t in list.where((t) => !t.income)) {
      byCat[t.category] = (byCat[t.category] ?? 0) + t.amount;
    }
    final cats =
        Category.expense
            .where(
              (e) => byCat.containsKey(e.id) || store.limits.containsKey(e.id),
            )
            .toList()
          ..sort((a, b) => (byCat[b.id] ?? 0).compareTo(byCat[a.id] ?? 0));

    // Kunlar bo'yicha guruhlash
    final groups = <String, List<Txn>>{};
    for (final t in list) {
      groups.putIfAbsent(F.key(t.date), () => []).add(t);
    }

    return AppPage(
      title: 'Pul',
      trailing: IconBtn(
        Icons.add_rounded,
        color: c.accent,
        onTap: () => editTxn(context, null),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 12),
          child: Row(
            children: [
              Pressable(
                onTap: () => _shift(-1),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.chevron_left_rounded,
                    color: c.accent,
                    size: 20,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  F.monthYear(_month),
                  textAlign: TextAlign.center,
                  style: T.headline.copyWith(color: c.label),
                ),
              ),
              Pressable(
                onTap: _isCurrent ? null : () => _shift(1),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: _isCurrent ? c.tertiary : c.accent,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        Card0(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Hozirgi balans',
                      style: T.footnote.copyWith(color: c.secondary),
                    ),
                  ),
                  Pressable(
                    onTap: () => askBalance(context, correcting: true),
                    child: Text(
                      'To\'g\'rilash',
                      style: T.footnote.copyWith(
                        color: c.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        F.money(store.balance),
                        style: T.number.copyWith(
                          color: store.balance < 0 ? c.danger : c.label,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('so\'m', style: T.headline.copyWith(color: c.secondary)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Mini(
                      label: 'Kirim',
                      value: '+${F.money(income)}',
                      color: c.accent,
                    ),
                  ),
                  Container(width: 0.5, height: 34, color: c.separator),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _Mini(
                      label: 'Chiqim',
                      value: F.money(expense),
                      color: c.label,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${F.monthYear(_month)} qoldig\'i: '
                '${income - expense >= 0 ? '+' : ''}${F.money(income - expense)} so\'m',
                style: T.footnote.copyWith(color: c.secondary),
              ),
            ],
          ),
        ),
        const GoalsSection(),
        Section(
          header: 'Chiqimlar',
          footer: 'Kategoriyani bosib oylik limit belgilang.',
          dividerIndent: kPad + 38,
          children: cats.isEmpty
              ? [
                  Cell(
                    leading: const Glyph(Icons.pie_chart_outline_rounded),
                    title: 'Limit belgilash',
                    subtitle: 'Masalan, oziq-ovqatga oyiga qancha ketadi',
                    chevron: true,
                    onTap: () async {
                      final i = await showActions(
                        context,
                        title: 'Kategoriya',
                        actions: Category.expense
                            .map((e) => (e.label, false))
                            .toList(),
                      );
                      if (i != null && mounted) _setLimit(Category.expense[i]);
                    },
                  ),
                ]
              : cats
                    .map(
                      (cat) => _CatRow(
                        cat: cat,
                        spent: byCat[cat.id] ?? 0,
                        limit: store.limits[cat.id],
                        onTap: () => _setLimit(cat),
                      ),
                    )
                    .toList(),
        ),
        if (list.isEmpty)
          const EmptyNote(
            'Bu oyda yozuv yo\'q.\nHar bir xarajatni darhol yozing: 5 soniya ketadi.',
          ),
        for (final e in groups.entries)
          Section(
            header: F.relativeDay(F.parseKey(e.key)),
            dividerIndent: kPad + 38,
            children: e.value.map((t) {
              final cat = Category.byId(t.category);
              return Cell(
                leading: Glyph(
                  cat.icon,
                  color: t.income ? c.accent : c.secondary,
                ),
                title: cat.label,
                subtitle: t.note.isEmpty ? null : t.note,
                trailing: Text(
                  '${t.income ? '+' : '−'}${F.money(t.amount)}',
                  style: T.body.copyWith(
                    color: t.income ? c.accent : c.label,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () => editTxn(context, t),
                onLongPress: () => _txnMenu(t),
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: T.footnote.copyWith(color: context.c.secondary)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: T.headline.copyWith(color: color)),
        ),
      ],
    );
  }
}

class _CatRow extends StatelessWidget {
  const _CatRow({
    required this.cat,
    required this.spent,
    required this.limit,
    required this.onTap,
  });
  final Category cat;
  final int spent;
  final int? limit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final over = limit != null && spent > limit!;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 12),
        child: Row(
          children: [
            Glyph(cat.icon, color: c.secondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          cat.label,
                          style: T.body.copyWith(color: c.label),
                        ),
                      ),
                      Text(
                        F.money(spent),
                        style: T.body.copyWith(
                          color: over ? c.danger : c.label,
                        ),
                      ),
                    ],
                  ),
                  if (limit != null) ...[
                    const SizedBox(height: 8),
                    ProgressLine(
                      value: spent / limit!,
                      color: over ? c.danger : null,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      over
                          ? 'Limitdan ${F.money(spent - limit!)} oshdi'
                          : '${F.money(limit! - spent)} qoldi · limit ${F.money(limit!)}',
                      style: T.footnote.copyWith(
                        color: over ? c.danger : c.secondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Kirim / chiqim kiritish ----------------

Future<void> editTxn(BuildContext context, Txn? t) =>
    showSheet(context, _TxnEditor(txn: t), full: true);

class _TxnEditor extends StatefulWidget {
  const _TxnEditor({this.txn});
  final Txn? txn;
  @override
  State<_TxnEditor> createState() => _TxnEditorState();
}

class _TxnEditorState extends State<_TxnEditor> {
  late bool _income = widget.txn?.income ?? false;
  late String _cat = widget.txn?.category ?? 'food';
  late DateTime _date = widget.txn?.date ?? DateTime.now();
  late final _amount = TextEditingController(
    text: widget.txn == null
        ? ''
        : _MoneyFormatter.fmt('${widget.txn!.amount}'),
  )..addListener(() => setState(() {}));
  late final _note = TextEditingController(text: widget.txn?.note ?? '');

  int get _value =>
      int.tryParse(_amount.text.replaceAll(RegExp(r'\D'), '')) ?? 0;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final store = AppScope.read(context);
    if (widget.txn != null) {
      widget.txn!
        ..amount = _value
        ..income = _income
        ..category = _cat
        ..date = _date
        ..note = _note.text.trim();
      store.updateTxn();
    } else {
      store.addTxn(
        Txn(
          id: newId(),
          amount: _value,
          income: _income,
          category: _cat,
          date: _date,
          note: _note.text.trim(),
        ),
      );
    }
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d != null) {
      setState(
        () =>
            _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final cats = _income ? Category.incomes : Category.expense;
    final today = F.dayOnly(DateTime.now());
    final dd = F.dayOnly(_date);
    final isToday = dd == today;
    final isYesterday = dd == today.subtract(const Duration(days: 1));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetBar(
          title: widget.txn == null ? 'Yangi yozuv' : 'Tahrirlash',
          onDone: _value > 0 ? _save : null,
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
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 20),
                child: Segmented<bool>(
                  items: const {false: 'Chiqim', true: 'Kirim'},
                  value: _income,
                  onChanged: (v) => setState(() {
                    _income = v;
                    _cat = v ? 'salary' : 'food';
                  }),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPad + 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amount,
                        autofocus: widget.txn == null,
                        keyboardType: TextInputType.number,
                        inputFormatters: [_MoneyFormatter()],
                        style: T.number.copyWith(
                          color: _income ? c.accent : c.label,
                        ),
                        decoration: InputDecoration(
                          hintText: '0',
                          hintStyle: T.number.copyWith(color: c.tertiary),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    Text(
                      'so\'m',
                      style: T.headline.copyWith(color: c.secondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 24),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: cats
                      .map(
                        (e) => Pill(
                          label: e.label,
                          icon: e.icon,
                          selected: e.id == _cat,
                          onTap: () => setState(() => _cat = e.id),
                        ),
                      )
                      .toList(),
                ),
              ),
              Section(
                children: [
                  FieldCell(controller: _note, hint: 'Izoh (ixtiyoriy)'),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPad),
                child: Wrap(
                  spacing: 8,
                  children: [
                    Pill(
                      label: 'Bugun',
                      selected: isToday,
                      onTap: () => setState(() => _date = DateTime.now()),
                    ),
                    Pill(
                      label: 'Kecha',
                      selected: isYesterday,
                      onTap: () => setState(
                        () => _date = DateTime.now().subtract(
                          const Duration(days: 1),
                        ),
                      ),
                    ),
                    Pill(
                      label: isToday || isYesterday
                          ? 'Boshqa kun'
                          : F.shortDate(_date),
                      icon: Icons.calendar_today_outlined,
                      selected: !isToday && !isYesterday,
                      onTap: _pickDate,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Raqamlarni "1 250 000" ko'rinishida guruhlaydi.
class _MoneyFormatter extends TextInputFormatter {
  static String fmt(String digits) {
    final s = digits
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final t = fmt(digits);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

// ---------------- Boshlang'ich balans ----------------

/// "Hozir qancha pulingiz bor?" Birinchi kirishda yoki balansni to'g'rilashda.
Future<void> askBalance(BuildContext context, {bool correcting = false}) {
  return showSheet(context, _BalanceSheet(correcting: correcting));
}

class _BalanceSheet extends StatefulWidget {
  const _BalanceSheet({required this.correcting});
  final bool correcting;
  @override
  State<_BalanceSheet> createState() => _BalanceSheetState();
}

class _BalanceSheetState extends State<_BalanceSheet> {
  final _cash = TextEditingController();
  final _card = TextEditingController();

  int _v(TextEditingController t) =>
      int.tryParse(t.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
  int get _total => _v(_cash) + _v(_card);

  @override
  void initState() {
    super.initState();
    _cash.addListener(() => setState(() {}));
    _card.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cash.dispose();
    _card.dispose();
    super.dispose();
  }

  Widget _field(
    String label,
    IconData icon,
    TextEditingController ctrl, {
    bool autofocus = false,
  }) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPad, vertical: 6),
      child: Row(
        children: [
          Glyph(icon),
          const SizedBox(width: 12),
          SizedBox(
            width: 64,
            child: Text(label, style: T.body.copyWith(color: c.label)),
          ),
          Expanded(
            child: TextField(
              controller: ctrl,
              autofocus: autofocus,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.right,
              inputFormatters: [_MoneyFormatter()],
              style: T.headline.copyWith(color: c.label, fontSize: 20),
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: T.headline.copyWith(color: c.tertiary, fontSize: 20),
                border: InputBorder.none,
                suffixText: ' so\'m',
                suffixStyle: T.callout.copyWith(color: c.secondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final store = AppScope.read(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetBar(
            title: widget.correcting
                ? 'Balansni to\'g\'rilash'
                : 'Hozir qancha pulingiz bor?',
            onDone: () {
              store.setActualBalance(_total);
              Navigator.pop(context);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad + 4, 4, kPad + 4, 18),
            child: Text(
              widget.correcting
                  ? 'Hozir qo\'lingizda va kartangizda aslida qancha bor? Ilova farqni o\'zi moslaydi.'
                  : 'Hisobni 0 dan emas, haqiqiy holatdan boshlaymiz. Naqd va kartadagi pulni yozing.',
              style: T.callout.copyWith(color: c.secondary, height: 1.4),
            ),
          ),
          Section(
            dividerIndent: kPad + 38,
            footer: 'Jami: ${F.money(_total)} so\'m',
            children: [
              _field('Naqd', Icons.payments_outlined, _cash, autofocus: true),
              _field('Karta', Icons.credit_card_rounded, _card),
            ],
          ),
          if (!widget.correcting)
            Pressable(
              onTap: () {
                store.skipBalanceQuestion();
                Navigator.pop(context);
              },
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Keyinroq',
                  style: T.subhead.copyWith(color: c.secondary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
