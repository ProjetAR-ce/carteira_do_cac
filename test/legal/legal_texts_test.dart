import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:carteira_cac/core/constants/app_constants.dart';
import 'package:carteira_cac/features/legal/data/legal_texts.dart';

/// O site publica os arquivos de docs/ e o app mostra a cópia embutida: os
/// dois precisam dizer a mesma coisa.
void main() {
  String doc(String name) => File('docs/$name').readAsStringSync().replaceAll('\r\n', '\n').trim();

  test('textos do app iguais aos de docs/', () {
    expect(LegalTexts.terms.trim(), doc('termos-de-uso.md'));
    expect(LegalTexts.privacy.trim(), doc('politica-de-privacidade.md'));
  });

  test('versão, empresa e contato batem com o código', () {
    for (final text in [LegalTexts.terms, LegalTexts.privacy]) {
      expect(text, contains('**Versão ${LegalTexts.version} ·'));
      expect(text, contains(AppConstants.companyName));
      expect(text, contains(AppConstants.companyCnpj));
      expect(text, contains(AppConstants.contactEmail));
      expect(text, contains(AppConstants.companyAddress));
    }
  });
}
