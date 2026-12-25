import 'package:carteira_cac/features/documents/data/document_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o arquivo compartilhado leva o nome do documento', () {
    expect(DocumentShare.fileName('Certificado de Registro (CR)', '.pdf'),
        'Certificado de Registro (CR).pdf');
    expect(DocumentShare.fileName('Registro da Arma (CRAF) — Modelo A', '.jpg'),
        'Registro da Arma (CRAF) — Modelo A.jpg');
  });

  test('tira o que os celulares não aceitam em nome de arquivo', () {
    expect(DocumentShare.fileName('Guia 1/2: "ida"\n', '.pdf'), 'Guia 1 2 ida.pdf');
    expect(DocumentShare.fileName(' ../ ', '.pdf'), '...pdf');
    expect(DocumentShare.fileName('', '.pdf'), 'Documento.pdf');
    expect(DocumentShare.fileName('a' * 200, '.pdf').length, 84);
  });
}
