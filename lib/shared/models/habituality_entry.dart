import 'package:flutter/material.dart';

/// Um registro de habitualidade: treino ou competição realizada em clube.
/// É controle pessoal; quem comprova a habitualidade é a entidade de tiro.
class HabitualityEntry {
  final int? id;
  final DateTime date;
  final String activity; // ActivityType.code
  final String club;
  final String? caliber;
  final int shots;
  final String? notes;
  final DateTime createdAt;

  const HabitualityEntry({
    this.id,
    required this.date,
    required this.activity,
    required this.club,
    this.caliber,
    required this.shots,
    this.notes,
    required this.createdAt,
  });

  factory HabitualityEntry.fromMap(Map<String, dynamic> map) => HabitualityEntry(
        id: map['id'] as int?,
        date: DateTime.parse(map['date'] as String),
        activity: map['activity'] as String,
        club: map['club'] as String,
        caliber: map['caliber'] as String?,
        shots: map['shots'] as int? ?? 0,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'date': date.toIso8601String(),
        'activity': activity,
        'club': club,
        'caliber': caliber,
        'shots': shots,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  HabitualityEntry copyWith({int? id}) => HabitualityEntry(
        id: id ?? this.id,
        date: date,
        activity: activity,
        club: club,
        caliber: caliber,
        shots: shots,
        notes: notes,
        createdAt: createdAt,
      );

  ActivityType get activityType => ActivityType.fromCode(activity);
}

enum ActivityType {
  treino('TREINO', 'Treino', Icons.gps_fixed_rounded),
  competicao('COMPETICAO', 'Competição', Icons.emoji_events_rounded);

  final String code;
  final String label;
  final IconData icon;
  const ActivityType(this.code, this.label, this.icon);

  static ActivityType fromCode(String code) =>
      ActivityType.values.firstWhere((e) => e.code == code, orElse: () => ActivityType.treino);
}
