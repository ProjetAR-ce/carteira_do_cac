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
  guiaTrafego('GUIA_TRAFEGO', 'Guias'),
  // Nota Fiscal e SIGMA saíram das opções de cadastro (feedback: nos
  // documentos da arma bastam CRAF, Guias e Outros). Continuam no enum só
  // para que quem já cadastrou um deles siga vendo o documento normalmente.
  notaFiscal('NOTA_FISCAL', 'Nota Fiscal'),
  sigma('SIGMA', 'Registro SIGMA'),
  // Nome interno e código de banco mantidos por compatibilidade com
  // documentos já cadastrados — só o rótulo mudou (feedback: "Certificado
  // de Clube" era desnecessário como categoria própria; RG/CNH é bem mais
  // comum, e carteirinha de clube/filiação cabem em "Outro").
  docPessoal('CERT_CLUBE', 'Documento Pessoal (RG/CNH)'),
  outro('OUTRO', 'Outros');

  final String code;
  final String label;
  const DocumentType(this.code, this.label);

  static DocumentType fromCode(String code) =>
      DocumentType.values.firstWhere((e) => e.code == code, orElse: () => DocumentType.outro);

  /// Tipos que não são mais oferecidos no cadastro, mantidos apenas para
  /// exibir documentos antigos sem quebrar nada.
  bool get isLegacy => this == DocumentType.notaFiscal || this == DocumentType.sigma;

  /// Só "Outros" precisa que a pessoa escreva um nome — nos demais tipos o
  /// próprio rótulo já identifica o documento, e a arma vinculada aparece
  /// no topo da tela (feedback: o campo "Nome do documento" era redundante).
  bool get needsTitle => this == DocumentType.outro;

  /// Documentos cuja data de vencimento alimenta os alertas do app — nesses
  /// a data é obrigatória; nos outros, opcional.
  bool get requiresExpiry =>
      this == DocumentType.cr ||
      this == DocumentType.craf ||
      this == DocumentType.guiaTrafego;

  /// Rótulo curto usado nos botões de seleção de tipo.
  String get shortLabel {
    switch (this) {
      case DocumentType.cr:          return 'CR';
      case DocumentType.craf:        return 'CRAF';
      case DocumentType.guiaTrafego: return 'Guias';
      case DocumentType.notaFiscal:  return 'Nota F.';
      case DocumentType.sigma:       return 'SIGMA';
      case DocumentType.docPessoal:  return 'RG/CNH';
      case DocumentType.outro:       return 'Outros';
    }
  }

  /// CRAF, Guia de Tráfego, Nota Fiscal e SIGMA são sempre de uma arma
  /// específica — não fazem sentido como documento pessoal solto.
  bool get isWeaponSpecific =>
      this == DocumentType.craf ||
      this == DocumentType.guiaTrafego ||
      this == DocumentType.notaFiscal ||
      this == DocumentType.sigma;

  /// Tipos oferecidos no cadastro conforme o contexto: dentro de uma arma
  /// (CRAF, Guias) ou como documento pessoal, solto (CR, RG/CNH).
  /// "Outros" vale para os dois casos.
  static List<DocumentType> forContext({required bool isGeneral}) {
    return DocumentType.values
        .where((t) => !t.isLegacy && (t.isWeaponSpecific == !isGeneral || t == DocumentType.outro))
        .toList();
  }

  IconData get icon {
    switch (this) {
      case DocumentType.cr:          return Icons.military_tech_rounded;
      case DocumentType.craf:        return Icons.gavel_rounded;
      case DocumentType.guiaTrafego: return Icons.directions_car_rounded;
      case DocumentType.notaFiscal:  return Icons.receipt_long_rounded;
      case DocumentType.sigma:       return Icons.track_changes_rounded;
      case DocumentType.docPessoal:  return Icons.badge_rounded;
      case DocumentType.outro:       return Icons.description_rounded;
    }
  }
}
