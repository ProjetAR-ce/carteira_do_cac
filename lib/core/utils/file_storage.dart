import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Copia fotos/arquivos escolhidos via image_picker ou file_picker (que
/// ficam em cache temporário e podem ser apagados pelo sistema a qualquer
/// momento) para um diretório permanente dentro dos dados do app.
class FileStorage {
  static const _uuid = Uuid();

  static Future<String> persistFile(String sourcePath) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final filesDir = Directory(p.join(docsDir.path, 'photos'));
    if (!await filesDir.exists()) {
      await filesDir.create(recursive: true);
    }
    final ext = p.extension(sourcePath);
    final destPath = p.join(filesDir.path, '${_uuid.v4()}$ext');
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  static Future<void> deleteFile(String? path) async {
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // arquivo já pode ter sido removido; ignora
    }
  }

  static bool isPdf(String? path) => path != null && path.toLowerCase().endsWith('.pdf');
}
