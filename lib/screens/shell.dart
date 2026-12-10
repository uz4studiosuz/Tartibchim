import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../data/store.dart';
import 'habits.dart';
import 'me.dart';
import 'money.dart';
import 'today.dart';

/// Pastki tab-panelli asosiy oyna.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _tabs = [
    (Icons.wb_sunny_outlined, Icons.wb_sunny_rounded, 'Bugun'),
    (Icons.check_circle_outline_rounded, Icons.check_circle_rounded, 'Odatlar'),
    (
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet_rounded,
      'Pul',
    ),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Men'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: const [
          TodayScreen(),
          HabitsScreen(),
          MoneyScreen(),
          MeScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: context.isDark ? 0.96 : 0.97),
          border: Border(top: BorderSide(color: c.separator, width: 0.5)),
        ),
        padding: EdgeInsets.only(bottom: bottom),
        height: kNavHeight + bottom,
        child: Row(
          children: List.generate(_tabs.length, (i) {
            final sel = i == _index;
            final t = _tabs[i];
            final color = sel ? c.accent : c.secondary;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (i != _index) {
                    tick();
                    setState(() => _index = i);
                    if (i == 2 &&
                        !AppScope.read(context).settings.balanceAsked) {
                      askBalance(context);
                    }
                  }
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(sel ? t.$2 : t.$1, color: color, size: 25),
                    const SizedBox(height: 3),
                    Text(
                      t.$3,
                      style: T.caption.copyWith(color: color, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
