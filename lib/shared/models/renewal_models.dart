import 'package:flutter/material.dart';

/// Item do checklist de renovação do CR.
class RenewalTask {
  final int? id;
  final String title;
  final bool done;
  final int sort;

  const RenewalTask({this.id, required this.title, required this.done, required this.sort});

  factory RenewalTask.fromMap(Map<String, dynamic> map) => RenewalTask(
        id: map['id'] as int?,
        title: map['title'] as String,
        done: (map['done'] as int? ?? 0) == 1,
        sort: map['sort'] as int? ?? 0,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'done': done ? 1 : 0,
        'sort': sort,
      };
}

/// Contato de apoio do CAC: despachante, advogado, clube, instrutor...
class RenewalContact {
  final int? id;
  final String name;
  final String role; // ContactRole.code
  final String? phone;
  final String? notes;
  final DateTime createdAt;

  const RenewalContact({
    this.id,
    required this.name,
    required this.role,
    this.phone,
    this.notes,
    required this.createdAt,
  });

  factory RenewalContact.fromMap(Map<String, dynamic> map) => RenewalContact(
        id: map['id'] as int?,
        name: map['name'] as String,
        role: map['role'] as String,
        phone: map['phone'] as String?,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'role': role,
        'phone': phone,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  ContactRole get contactRole => ContactRole.fromCode(role);
}

enum ContactRole {
  despachante('DESPACHANTE', 'Despachante', Icons.work_outline_rounded),
  advogado('ADVOGADO', 'Advogado', Icons.gavel_rounded),
  clube('CLUBE', 'Clube de tiro', Icons.emoji_events_outlined),
  instrutor('INSTRUTOR', 'Instrutor', Icons.school_outlined),
  outro('OUTRO', 'Outro', Icons.person_outline_rounded);

  final String code;
  final String label;
  final IconData icon;
  const ContactRole(this.code, this.label, this.icon);

  static ContactRole fromCode(String code) =>
      ContactRole.values.firstWhere((e) => e.code == code, orElse: () => ContactRole.outro);
}
