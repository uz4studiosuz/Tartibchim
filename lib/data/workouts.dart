import 'package:flutter/material.dart';

/// Uy sharoitida, jihozsiz bajariladigan mashq.
class Exercise {
  const Exercise(this.id, this.name, this.cue, this.icon);
  final String id;
  final String name;
  final String cue; // qisqa texnika eslatmasi
  final IconData icon;

  static const all = <String, Exercise>{
    'jacks': Exercise(
      'jacks',
      'Yulduz sakrash',
      'Qo\'l va oyoqlarni bir vaqtda yoying, yengil sakrang.',
      Icons.emoji_people_rounded,
    ),
    'squat': Exercise(
      'squat',
      'O\'tirib-turish',
      'Tovonlar yerda, bel tik. Son yerga parallel bo\'lguncha tushing.',
      Icons.accessibility_new_rounded,
    ),
    'pushup': Exercise(
      'pushup',
      'Otjimaniya',
      'Tana to\'g\'ri chiziq. Qiyin bo\'lsa, tizzada bajaring.',
      Icons.fitness_center_rounded,
    ),
    'plank': Exercise(
      'plank',
      'Planka',
      'Tirsaklarda turing, qorinni tarang tuting, bel egilmasin.',
      Icons.sports_gymnastics_rounded,
    ),
    'knees': Exercise(
      'knees',
      'Joyida yugurish',
      'Tizzalarni bel balandligigacha ko\'taring, tez-tez.',
      Icons.directions_run_rounded,
    ),
    'lunge': Exercise(
      'lunge',
      'Hamla',
      'Bir oyoq oldinga, ikkala tizza 90°. Oyoqlarni almashtiring.',
      Icons.directions_walk_rounded,
    ),
    'bridge': Exercise(
      'bridge',
      'Ko\'prik',
      'Chalqancha yotib, dumbani yuqoriga ko\'taring va ushlang.',
      Icons.self_improvement_rounded,
    ),
    'burpee': Exercise(
      'burpee',
      'Berpi',
      'O\'tiring, oyoqlarni orqaga tashlang, qayting va sakrang.',
      Icons.sports_martial_arts_rounded,
    ),
    'climber': Exercise(
      'climber',
      'Tog\' chiqish',
      'Planka holatida tizzalarni navbat bilan ko\'krakka torting.',
      Icons.landscape_rounded,
    ),
    'crunch': Exercise(
      'crunch',
      'Qorin press',
      'Yelkalarni yerdan uzing, bo\'yinni tortmang.',
      Icons.airline_seat_flat_rounded,
    ),
    'legraise': Exercise(
      'legraise',
      'Oyoq ko\'tarish',
      'Chalqancha yotib, to\'g\'ri oyoqlarni sekin ko\'taring.',
      Icons.airline_seat_legroom_extra_rounded,
    ),
    'superman': Exercise(
      'superman',
      'Supermen',
      'Qorinda yotib, qo\'l va oyoqlarni birga ko\'taring.',
      Icons.flight_rounded,
    ),
    'dips': Exercise(
      'dips',
      'Stulda otjimaniya',
      'Stul chetiga tayanib, tirsaklarni orqaga bukib tushing.',
      Icons.chair_rounded,
    ),
  };
}

/// Interval mashg'ulot: har bir mashq [work] soniya, orasida [rest] dam,
/// [rounds] marta aylanadi, aylanmalar orasida [roundRest] dam.
class Workout {
  const Workout({
    required this.id,
    required this.title,
    required this.level,
    required this.exercises,
    required this.work,
    required this.rest,
    required this.rounds,
    this.roundRest = 60,
    this.note = '',
  });
  final String id;
  final String title;
  final String level;
  final List<String> exercises;
  final int work;
  final int rest;
  final int rounds;
  final int roundRest;
  final String note;

  Workout copyWith({int? work, int? rest, int? rounds}) => Workout(
    id: id,
    title: title,
    level: level,
    exercises: exercises,
    work: work ?? this.work,
    rest: rest ?? this.rest,
    rounds: rounds ?? this.rounds,
    roundRest: roundRest,
    note: note,
  );

  int get totalSeconds {
    final n = exercises.length;
    return rounds * (n * work + (n - 1) * rest) + (rounds - 1) * roundRest;
  }

  static const presets = [
    Workout(
      id: 'morning',
      title: 'Ertalabki uyg\'onish',
      level: 'Oson',
      note: 'Bomdoddan keyin qonni yurgizish uchun.',
      exercises: ['jacks', 'squat', 'pushup', 'knees', 'plank'],
      work: 30,
      rest: 15,
      rounds: 1,
    ),
    Workout(
      id: 'starter',
      title: 'Boshlovchi aylanma',
      level: 'Oson',
      note: 'Butun tana uchun asos. Haftada 3 marta.',
      exercises: ['squat', 'pushup', 'bridge', 'knees', 'plank'],
      work: 30,
      rest: 20,
      rounds: 3,
    ),
    Workout(
      id: 'cross',
      title: 'Kuchli aylanma',
      level: 'O\'rta',
      note: 'Krossfit uslubida: tez almashinuv, qisqa dam.',
      exercises: ['burpee', 'squat', 'pushup', 'climber', 'lunge', 'plank'],
      work: 40,
      rest: 20,
      rounds: 3,
    ),
    Workout(
      id: 'tabata',
      title: 'Tabata, 4 daqiqa',
      level: 'Qiyin',
      note: '20 soniya bor kuch bilan, 10 soniya dam. Vaqt kam bo\'lganda.',
      exercises: ['squat', 'climber'],
      work: 20,
      rest: 10,
      rounds: 4,
      roundRest: 10,
    ),
    Workout(
      id: 'core',
      title: 'Qorin va bel',
      level: 'O\'rta',
      note: 'Qomat va bel og\'rig\'ining oldini olish uchun.',
      exercises: ['crunch', 'plank', 'legraise', 'bridge', 'superman'],
      work: 40,
      rest: 20,
      rounds: 2,
    ),
    Workout(
      id: 'upper',
      title: 'Qo\'l va ko\'krak',
      level: 'O\'rta',
      exercises: ['pushup', 'dips', 'plank', 'pushup', 'climber'],
      work: 35,
      rest: 25,
      rounds: 3,
    ),
  ];

  static Workout byId(String id) =>
      presets.firstWhere((e) => e.id == id, orElse: () => presets.first);
}

class WorkoutLog {
  WorkoutLog({
    required this.date,
    required this.workoutId,
    required this.seconds,
  });
  final DateTime date;
  final String workoutId;
  final int seconds;

  Map<String, dynamic> toJson() => {
    'd': date.millisecondsSinceEpoch,
    'w': workoutId,
    's': seconds,
  };
  factory WorkoutLog.fromJson(Map<String, dynamic> j) => WorkoutLog(
    date: DateTime.fromMillisecondsSinceEpoch(j['d']),
    workoutId: j['w'] ?? '',
    seconds: (j['s'] as num?)?.toInt() ?? 0,
  );
}
