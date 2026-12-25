import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Escolha da pessoa sobre contar exibições e toques em anúncios. É um
/// consentimento: começa desligado e não faz parte do aceite dos termos.
class AdMetricsPreference {
  static final AdMetricsPreference instance = AdMetricsPreference.forTest(getApplicationSupportDirectory);

  @visibleForTesting
  AdMetricsPreference.forTest(this._directory);

  final Future<Directory> Function() _directory;

  static const fileName = 'contagem_anuncios.json';

  Future<File> _file() async => File(p.join((await _directory()).path, fileName));

  /// Sem escolha gravada, ou se ela não puder ser lida, não conta.
  Future<bool> isEnabled() async {
    try {
      final data = jsonDecode(await (await _file()).readAsString());
      return data is Map && data['permitido'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({'permitido': enabled, 'escolhido_em': DateTime.now().toUtc().toIso8601String()}),
      flush: true,
    );
    await tmp.rename(file.path);
  }
}
