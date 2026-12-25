import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'legal_texts.dart';

/// Registro do aceite dos termos: versão e data, num arquivo só deste
/// serviço. Fica fora do armazenamento seguro para que remover o PIN não
/// apague o aceite.
class ConsentService {
  static final ConsentService instance = ConsentService.forTest(getApplicationSupportDirectory);

  @visibleForTesting
  ConsentService.forTest(this._directory, {this.version = LegalTexts.version});

  final Future<Directory> Function() _directory;
  final String version;

  static const fileName = 'aceite_termos.json';

  Future<File> _file() async => File(p.join((await _directory()).path, fileName));

  /// `false` quando nunca aceitou, quando a versão mudou ou quando o arquivo
  /// não pôde ser lido: na dúvida, pergunta de novo.
  Future<bool> isAccepted() async {
    try {
      final data = jsonDecode(await (await _file()).readAsString());
      return data is Map && data['versao'] == version && DateTime.tryParse('${data['aceito_em']}') != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> accept() async {
    final file = await _file();
    await file.parent.create(recursive: true);
    // Grava ao lado e troca: fechar o app no meio não deixa arquivo cortado.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({'versao': version, 'aceito_em': DateTime.now().toUtc().toIso8601String()}),
      flush: true,
    );
    await tmp.rename(file.path);
  }
}
