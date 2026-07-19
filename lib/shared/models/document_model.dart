import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class DocumentModel {
  final int? id;
  final int? weaponId;
  final String type;
  final String title;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final String? photoPath;
  final String? notes;
  final DateTime createdAt;

  const DocumentModel({
    this.id,
    this.weaponId,
    required this.type,
    required this.title,
    this.issueDate,
    this.expiryDate,
    this.photoPath,
    this.notes,
    required this.createdAt,
  });

  factory DocumentModel.fromMap(Map<String, dynamic> map) => DocumentModel(
        id: map['id'] as int?,
        weaponId: map['weapon_id'] as int?,
        type: map['type'] as String,
        title: map['title'] as String,
        issueDate: map['issue_date'] != null ? DateTime.parse(map['issue_date'] as String) : null,
        expiryDate: map['expiry_date'] != null ? DateTime.parse(map['expiry_date'] as String) : null,
        photoPath: map['photo_path'] as String?,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'weapon_id': weaponId,
        'type': type,
        'title': title,
        'issue_date': issueDate?.toIso8601String(),
        'expiry_date': expiryDate?.toIso8601String(),
        'photo_path': photoPath,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  DocumentModel copyWith({
    int? id,
    int? weaponId,
    String? type,
    String? title,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? photoPath,
    String? notes,
  }) =>
      DocumentModel(
        id: id ?? this.id,
        weaponId: weaponId ?? this.weaponId,
        type: type ?? this.type,
        title: title ?? this.title,
        issueDate: issueDate ?? this.issueDate,
        expiryDate: expiryDate ?? this.expiryDate,
        photoPath: photoPath ?? this.photoPath,
        notes: notes ?? this.notes,
        createdAt: createdAt,
      );

  int? get daysUntilExpiry {
    if (expiryDate == null) return null;
    return expiryDate!.difference(DateTime.now()).inDays;
  }

  ExpiryStatus get expiryStatus {
    final days = daysUntilExpiry;
    if (days == null) return ExpiryStatus.noExpiry;
    if (days < 0) return ExpiryStatus.expired;
    if (days <= 15) return ExpiryStatus.urgent;
    if (days <= 30) return ExpiryStatus.alert;
    if (days <= 60) return ExpiryStatus.warning;
    return ExpiryStatus.ok;
  }
}

enum ExpiryStatus {
  ok,
  warning,
  alert,
  urgent,
  expired,
  noExpiry;

  Color get color {
    switch (this) {
      case ExpiryStatus.ok:       return AppColors.statusOk;
      case ExpiryStatus.warning:  return AppColors.statusWarning;
      case ExpiryStatus.alert:    return AppColors.statusAlert;
      case ExpiryStatus.urgent:   return AppColors.statusUrgent;
      case ExpiryStatus.expired:  return AppColors.statusExpired;
      case ExpiryStatus.noExpiry: return AppColors.textDisabled;
    }
  }

  String get label {
    switch (this) {
      case ExpiryStatus.ok:       return 'Em dia';
      case ExpiryStatus.warning:  return 'Atenção';
      case ExpiryStatus.alert:    return 'Alerta';
      case ExpiryStatus.urgent:   return 'Urgente';
      case ExpiryStatus.expired:  return 'Vencido';
      case ExpiryStatus.noExpiry: return 'Sem validade';
    }
  }
}

enum DocumentType {
  cr('CR', 'Certificado de Registro'),
  craf('CRAF', 'Cert. Registro da Arma'),
  guiaTrafego('GUIA_TRAFEGO', 'Guia de Tráfego'),
  notaFiscal('NOTA_FISCAL', 'Nota Fiscal'),
  sigma('SIGMA', 'Registro SIGMA'),
  certClube('CERT_CLUBE', 'Certificado de Clube'),
  outro('OUTRO', 'Outro documento');

  final String code;
  final String label;
  const DocumentType(this.code, this.label);

  static DocumentType fromCode(String code) =>
      DocumentType.values.firstWhere((e) => e.code == code, orElse: () => DocumentType.outro);

  /// CRAF, Guia de Tráfego, Nota Fiscal e SIGMA são sempre de uma arma
  /// específica — não fazem sentido como documento pessoal solto.
  bool get isWeaponSpecific =>
      this == DocumentType.craf ||
      this == DocumentType.guiaTrafego ||
      this == DocumentType.notaFiscal ||
      this == DocumentType.sigma;

  /// Tipos sugeridos de acordo com o contexto de cadastro: dentro de uma
  /// arma (CRAF, Guia, Nota Fiscal, SIGMA) ou como documento pessoal,
  /// solto (CR, Certificado de Clube). "Outro" vale para os dois casos.
  static List<DocumentType> forContext({required bool isGeneral}) {
    return DocumentType.values.where((t) => t.isWeaponSpecific == !isGeneral || t == DocumentType.outro).toList();
  }

  IconData get icon {
    switch (this) {
      case DocumentType.cr:          return Icons.military_tech_rounded;
      case DocumentType.craf:        return Icons.gavel_rounded;
      case DocumentType.guiaTrafego: return Icons.directions_car_rounded;
      case DocumentType.notaFiscal:  return Icons.receipt_long_rounded;
      case DocumentType.sigma:       return Icons.track_changes_rounded;
      case DocumentType.certClube:   return Icons.emoji_events_rounded;
      case DocumentType.outro:       return Icons.description_rounded;
    }
  }
}
