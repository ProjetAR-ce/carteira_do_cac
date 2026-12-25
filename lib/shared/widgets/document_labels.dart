import 'package:intl/intl.dart';
import '../../core/utils/civil_date.dart';
import '../models/document_model.dart';

/// Nomes por extenso dos tipos de documento, como aparecem na tela.
extension DocumentTypeFullName on DocumentType {
  String get fullName {
    switch (this) {
      case DocumentType.cr:
        return 'Certificado de Registro (CR)';
      case DocumentType.craf:
        return 'Registro da Arma (CRAF)';
      case DocumentType.guiaTrafego:
        return 'Guia de Tráfego';
      case DocumentType.notaFiscal:
        return 'Nota Fiscal';
      case DocumentType.sigma:
        return 'Registro SIGMA';
      case DocumentType.docPessoal:
        return 'Documento Pessoal (RG/CNH)';
      case DocumentType.outro:
        return 'Outro documento';
    }
  }
}

/// Títulos que o próprio app gravava em versões anteriores. Quem já tem um
/// documento salvo assim passa a ver o nome por extenso, sem mexer no banco.
const _oldDefaultTitles = {'Guias', 'Cert. Registro da Arma', 'Certificado de Registro'};

/// Título para exibição. Um nome digitado pela pessoa nunca é trocado.
String documentTitle(DocumentModel doc) {
  final type = DocumentType.fromCode(doc.type);
  if (type.needsTitle) return doc.title;
  final isDefault = doc.title == type.label || _oldDefaultTitles.contains(doc.title);
  return isDefault ? type.fullName : doc.title;
}

String _days(int n) => n == 1 ? '1 dia' : '$n dias';

/// "Vencido há 5 dias", "Vence hoje", "Vence em 12 dias"...
String expiryPhrase(DateTime expiry, {DateTime? now}) {
  final days = CivilDate.daysBetween(now ?? DateTime.now(), expiry);
  if (days < 0) return 'Vencido há ${_days(-days)}';
  if (days == 0) return 'Vence hoje';
  if (days == 1) return 'Vence amanhã';
  return 'Vence em ${_days(days)}';
}

/// Igual a [expiryPhrase], com a data: "Vence em 12 dias (06/01/2027)".
String expiryPhraseWithDate(DateTime expiry, {DateTime? now}) =>
    '${expiryPhrase(expiry, now: now)} (${DateFormat('dd/MM/yyyy').format(expiry)})';
