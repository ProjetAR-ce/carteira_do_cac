class Weapon {
  final int? id;
  final String name;
  final String brand;
  final String caliber;
  final String serialNumber;
  final String? sigmaNumber;
  final String type;
  final String? photoPath;
  final String? notes;
  final DateTime createdAt;

  const Weapon({
    this.id,
    required this.name,
    required this.brand,
    required this.caliber,
    required this.serialNumber,
    this.sigmaNumber,
    required this.type,
    this.photoPath,
    this.notes,
    required this.createdAt,
  });

  factory Weapon.fromMap(Map<String, dynamic> map) => Weapon(
        id: map['id'] as int?,
        name: map['name'] as String,
        brand: map['brand'] as String,
        caliber: map['caliber'] as String,
        serialNumber: map['serial_number'] as String,
        sigmaNumber: map['sigma_number'] as String?,
        type: map['type'] as String,
        photoPath: map['photo_path'] as String?,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'brand': brand,
        'caliber': caliber,
        'serial_number': serialNumber,
        'sigma_number': sigmaNumber,
        'type': type,
        'photo_path': photoPath,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  Weapon copyWith({
    int? id,
    String? name,
    String? brand,
    String? caliber,
    String? serialNumber,
    String? sigmaNumber,
    String? type,
    String? photoPath,
    String? notes,
  }) =>
      Weapon(
        id: id ?? this.id,
        name: name ?? this.name,
        brand: brand ?? this.brand,
        caliber: caliber ?? this.caliber,
        serialNumber: serialNumber ?? this.serialNumber,
        sigmaNumber: sigmaNumber ?? this.sigmaNumber,
        type: type ?? this.type,
        photoPath: photoPath ?? this.photoPath,
        notes: notes ?? this.notes,
        createdAt: createdAt,
      );
}

enum WeaponType {
  pistola('Pistola'),
  revolver('Revólver'),
  espingarda('Espingarda'),
  carabina('Carabina/Fuzil'),
  outro('Outro');

  final String label;
  const WeaponType(this.label);

  /// Aceita valores legados gravados como "rifle" (enum antigo, fundido
  /// com "carabina" pois são o mesmo tipo de arma na prática).
  static WeaponType fromString(String value) {
    if (value == 'rifle') return WeaponType.carabina;
    return WeaponType.values.firstWhere((e) => e.name == value, orElse: () => WeaponType.outro);
  }
}
