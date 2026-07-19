/// Lançamento no controle de munição: compra (entrada) ou consumo (saída),
/// sempre com quantidade positiva — o sinal vem do tipo.
class AmmoEntry {
  final int? id;
  final DateTime date;
  final String caliber;
  final int quantity;
  final String entryType; // AmmoEntryType.code
  final String? notes;
  final DateTime createdAt;

  const AmmoEntry({
    this.id,
    required this.date,
    required this.caliber,
    required this.quantity,
    required this.entryType,
    this.notes,
    required this.createdAt,
  });

  factory AmmoEntry.fromMap(Map<String, dynamic> map) => AmmoEntry(
        id: map['id'] as int?,
        date: DateTime.parse(map['date'] as String),
        caliber: map['caliber'] as String,
        quantity: map['quantity'] as int,
        entryType: map['entry_type'] as String,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'date': date.toIso8601String(),
        'caliber': caliber,
        'quantity': quantity,
        'entry_type': entryType,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  AmmoEntry copyWith({int? id}) => AmmoEntry(
        id: id ?? this.id,
        date: date,
        caliber: caliber,
        quantity: quantity,
        entryType: entryType,
        notes: notes,
        createdAt: createdAt,
      );

  bool get isPurchase => entryType == AmmoEntryType.compra.code;
}

enum AmmoEntryType {
  compra('COMPRA', 'Compra'),
  consumo('CONSUMO', 'Consumo');

  final String code;
  final String label;
  const AmmoEntryType(this.code, this.label);
}
