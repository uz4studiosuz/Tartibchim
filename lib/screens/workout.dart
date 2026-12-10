import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/format.dart';
import '../core/heatmap.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../data/store.dart';
import '../data/workouts.dart';

String _mins(int sec) {
  final m = sec ~/ 60;
  final s = sec % 60;
  if (m == 0) return '$s soniya';
  return s == 0 ? '$m daqiqa' : '$m daq $s son';
}

Future<void> openWorkouts(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute(builder: (_) => const WorkoutsScreen()));

// ---------------- Ro'yxat ----------------

class WorkoutsScreen extends StatelessWidget {
  const WorkoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final now = F.dayOnly(DateTime.now());
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final week = store.workouts.where((w) => !w.date.isBefore(monday)).toList();
    final weekMin = week.fold<int>(0, (a, w) => a + w.seconds) ~/ 60;
    bool trained(DateTime d) => store.workoutsOn(d).isNotEmpty;

    return SubPage(
      title: 'Mashqlar',
      children: [
        Card0(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Num(value: '${week.length}', label: 'shu hafta'),
                  ),
                  Expanded(
                    child: _Num(value: '$weekMin', label: 'daqiqa'),
                  ),
                  Expanded(
                    child: _Num(
                      value: '${store.streakOn(trained)}',
                      label: 'kun streak',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Heatmap(
                value: (d) {
                  final s = store
                      .workoutsOn(d)
                      .fold<int>(0, (a, w) => a + w.seconds);
                  return s == 0
                      ? 0
                      : (s / 900)
                            .clamp(0.2, 1)
                            .toDouble(); // 15 daqiqa = to'liq
                },
                onTapDay: (d) {
                  final l = store.workoutsOn(d);
                  showDayInfo(
                    context,
                    d,
                    l.isEmpty
                        ? 'mashq yo\'q'
                        : _mins(l.fold(0, (a, w) => a + w.seconds)),
                  );
                },
              ),
            ],
          ),
        ),
        Section(
          header: 'Mashg\'ulotlar',
          footer:
              'Jihoz kerak emas. Mashq tugagach, «Sport» odati avtomatik belgilanadi.',
          dividerIndent: kPad + 52,
          children: Workout.presets.map((w) {
            return Cell(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Exercise.all[w.exercises.first]!.icon,
                  color: c.accent,
                  size: 22,
                ),
              ),
              title: w.title,
              subtitle:
                  '${_mins(w.totalSeconds)} · ${w.exercises.length} mashq × ${w.rounds} · ${w.level}',
              chevron: true,
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => _SetupScreen(base: w))),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _Num extends StatelessWidget {
  const _Num({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: T.title.copyWith(color: c.label, fontSize: 26)),
        Text(label, style: T.footnote.copyWith(color: c.secondary)),
      ],
    );
  }
}

// ---------------- Sozlash ----------------

class _SetupScreen extends StatefulWidget {
  const _SetupScreen({required this.base});
  final Workout base;
  @override
  State<_SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<_SetupScreen> {
  late Workout _w = widget.base;

  Widget _stepper(
    String label,
    int value,
    int step,
    int min,
    int max,
    String unit,
    ValueChanged<int> on,
  ) {
    final c = context.c;
    return Cell(
      title: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBtn(
            Icons.remove_rounded,
            onTap: value > min
                ? () {
                    tick();
                    on(value - step);
                  }
                : null,
            color: c.label,
          ),
          SizedBox(
            width: 70,
            child: Text(
              '$value $unit',
              textAlign: TextAlign.center,
              style: T.headline.copyWith(color: c.label),
            ),
          ),
          IconBtn(
            Icons.add_rounded,
            onTap: value < max
                ? () {
                    tick();
                    on(value + step);
                  }
                : null,
            color: c.label,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(
        title: Text(_w.title),
        leading: const BackBtn(),
        titleSpacing: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          if (_w.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(kPad + 4, 0, kPad + 4, 20),
              child: Text(
                _w.note,
                style: T.callout.copyWith(color: c.secondary, height: 1.4),
              ),
            ),
          Section(
            header: 'Vaqt',
            footer:
                'Jami: ${_mins(_w.totalSeconds)}. O\'zingizga moslang, asta-sekin oshiring.',
            children: [
              _stepper(
                'Mashq',
                _w.work,
                5,
                10,
                120,
                'son',
                (v) => setState(() => _w = _w.copyWith(work: v)),
              ),
              _stepper(
                'Dam olish',
                _w.rest,
                5,
                0,
                120,
                'son',
                (v) => setState(() => _w = _w.copyWith(rest: v)),
              ),
              _stepper(
                'Aylanma',
                _w.rounds,
                1,
                1,
                10,
                'ta',
                (v) => setState(() => _w = _w.copyWith(rounds: v)),
              ),
            ],
          ),
          Section(
            header: 'Mashqlar tartibi',
            dividerIndent: kPad + 38,
            children: [
              for (var i = 0; i < _w.exercises.length; i++)
                Cell(
                  leading: Glyph(Exercise.all[_w.exercises[i]]!.icon),
                  title: '${i + 1}. ${Exercise.all[_w.exercises[i]]!.name}',
                  subtitle: Exercise.all[_w.exercises[i]]!.cue,
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(
          kPad,
          8,
          kPad,
          MediaQuery.paddingOf(context).bottom + 10,
        ),
        child: PrimaryButton(
          label: 'Boshlash',
          onTap: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => WorkoutPlayer(workout: _w),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Taymer ----------------

enum _Kind { prepare, work, rest, roundRest }

class _Phase {
  const _Phase(this.kind, this.seconds, {this.exercise, this.round = 0});
  final _Kind kind;
  final int seconds;
  final Exercise? exercise;
  final int round;
}

class WorkoutPlayer extends StatefulWidget {
  const WorkoutPlayer({super.key, required this.workout});
  final Workout workout;
  @override
  State<WorkoutPlayer> createState() => _WorkoutPlayerState();
}

class _WorkoutPlayerState extends State<WorkoutPlayer> {
  late final List<_Phase> _phases = _build(widget.workout);
  int _i = 0;
  Duration _elapsedInPhase = Duration.zero;
  DateTime? _tickAt;
  bool _paused = false;
  bool _done = false;
  Duration _active = Duration.zero;
  int _lastBeep = -1;
  Timer? _timer;

  static List<_Phase> _build(Workout w) {
    final list = <_Phase>[const _Phase(_Kind.prepare, 10)];
    for (var r = 0; r < w.rounds; r++) {
      for (var e = 0; e < w.exercises.length; e++) {
        list.add(
          _Phase(
            _Kind.work,
            w.work,
            exercise: Exercise.all[w.exercises[e]],
            round: r,
          ),
        );
        final lastInRound = e == w.exercises.length - 1;
        if (!lastInRound && w.rest > 0)
          list.add(_Phase(_Kind.rest, w.rest, round: r));
      }
      if (r < w.rounds - 1 && w.roundRest > 0)
        list.add(_Phase(_Kind.roundRest, w.roundRest, round: r));
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    _tickAt = DateTime.now();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  _Phase get _p => _phases[_i];
  int get _left => (_p.seconds - _elapsedInPhase.inMilliseconds / 1000)
      .ceil()
      .clamp(0, 9999);

  void _tick() {
    final now = DateTime.now();
    final dt = now.difference(_tickAt!);
    _tickAt = now;
    if (_paused || _done) return;
    setState(() {
      _elapsedInPhase += dt;
      if (_p.kind != _Kind.prepare) _active += dt;
      final left = _left;
      if (left <= 3 && left > 0 && left != _lastBeep) {
        _lastBeep = left;
        SystemSound.play(SystemSoundType.click);
        HapticFeedback.lightImpact();
      }
      if (_elapsedInPhase.inMilliseconds >= _p.seconds * 1000) _next();
    });
  }

  void _next() {
    _elapsedInPhase = Duration.zero;
    _lastBeep = -1;
    if (_i >= _phases.length - 1) {
      _finish();
      return;
    }
    _i++;
    HapticFeedback.heavyImpact();
  }

  void _prev() {
    setState(() {
      _elapsedInPhase = Duration.zero;
      _lastBeep = -1;
      if (_i > 0) _i--;
    });
  }

  void _finish() {
    _done = true;
    AppScope.read(context).logWorkout(
      WorkoutLog(
        date: DateTime.now(),
        workoutId: widget.workout.id,
        seconds: _active.inSeconds,
      ),
    );
    HapticFeedback.heavyImpact();
  }

  Future<void> _close() async {
    if (_done || _i == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _paused = true);
    final ok = await confirmAction(
      context,
      title: 'Mashqni to\'xtatasizmi?',
      message: 'Bajarilgan qismi saqlanmaydi.',
      action: 'To\'xtatish',
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final pad = MediaQuery.paddingOf(context);
    if (_done)
      return _FinishView(workout: widget.workout, seconds: _active.inSeconds);

    final isWork = _p.kind == _Kind.work;
    final color = isWork ? c.accent : c.secondary;
    final progress = _elapsedInPhase.inMilliseconds / (_p.seconds * 1000);
    final next = _phases
        .skip(_i + 1)
        .firstWhere(
          (p) => p.kind == _Kind.work,
          orElse: () => const _Phase(_Kind.rest, 0),
        );
    final overall = (_i + progress) / _phases.length;
    final size = MediaQuery.sizeOf(context).width * 0.66;

    final title = switch (_p.kind) {
      _Kind.prepare => 'Tayyorlaning',
      _Kind.work => _p.exercise!.name,
      _Kind.rest => 'Dam oling',
      _Kind.roundRest => 'Aylanma tugadi',
    };
    final sub = switch (_p.kind) {
      _Kind.prepare => 'Birinchi: ${next.exercise?.name ?? ''}',
      _Kind.work => _p.exercise!.cue,
      _Kind.rest || _Kind.roundRest =>
        next.exercise == null ? '' : 'Keyingi: ${next.exercise!.name}',
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        body: Padding(
          padding: EdgeInsets.fromLTRB(
            kPad,
            pad.top + 8,
            kPad,
            pad.bottom + 16,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconBtn(
                    Icons.close_rounded,
                    onTap: _close,
                    color: c.secondary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: ProgressLine(value: overall, height: 5)),
                  const SizedBox(width: 14),
                  Text(
                    '${_p.round + 1}/${widget.workout.rounds}',
                    style: T.subhead.copyWith(color: c.secondary),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (isWork) Icon(_p.exercise!.icon, size: 34, color: color),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: T.largeTitle.copyWith(color: c.label),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Text(
                  sub,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: T.callout.copyWith(color: c.secondary, height: 1.35),
                ),
              ),
              const SizedBox(height: 16),
              // Halqa qolgan bo'sh joyga moslashadi: kichik ekranda ham sig'adi.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final ring = [
                      size,
                      box.maxHeight - 16,
                      box.maxWidth,
                    ].reduce((a, b) => a < b ? a : b);
                    return Center(
                      child: SizedBox(
                        width: ring,
                        height: ring,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: 1 - progress.clamp(0, 1),
                                strokeWidth: 10,
                                strokeCap: StrokeCap.round,
                                backgroundColor: c.fill,
                                color: color,
                              ),
                            ),
                            Text(
                              '$_left',
                              style: T.number.copyWith(
                                fontSize: ring * 0.38,
                                color: _paused ? c.tertiary : c.label,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconBtn(
                    Icons.skip_previous_rounded,
                    onTap: _i > 0 ? _prev : null,
                  ),
                  const SizedBox(width: 28),
                  Pressable(
                    onTap: () => setState(() => _paused = !_paused),
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: c.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 40,
                        color: c.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 28),
                  IconBtn(
                    Icons.skip_next_rounded,
                    onTap: () => setState(_next),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinishView extends StatelessWidget {
  const _FinishView({required this.workout, required this.seconds});
  final Workout workout;
  final int seconds;
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final c = context.c;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.fromLTRB(
          kPad + 4,
          pad.top + 72,
          kPad + 4,
          pad.bottom + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.check_circle_rounded, size: 56, color: c.accent),
            const SizedBox(height: 18),
            Text('Barakalla!', style: T.largeTitle.copyWith(color: c.label)),
            const SizedBox(height: 10),
            Text(
              '«${workout.title}» tugadi. Tanangizga haq berdingiz. «Sport» odati bugun uchun belgilandi.',
              style: T.body.copyWith(color: c.secondary, height: 1.4),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: _Num(value: _mins(seconds), label: 'vaqt'),
                ),
                Expanded(
                  child: _Num(
                    value: '${workout.exercises.length * workout.rounds}',
                    label: 'mashq',
                  ),
                ),
                Expanded(
                  child: _Num(
                    value: '${store.workouts.length}',
                    label: 'jami mashg\'ulot',
                  ),
                ),
              ],
            ),
            const Spacer(),
            PrimaryButton(
              label: 'Tayyor',
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
