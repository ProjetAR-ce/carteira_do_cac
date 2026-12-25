import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Copia fotos/arquivos escolhidos via image_picker ou file_picker (que
/// ficam em cache temporário e podem ser apagados pelo sistema a qualquer
/// momento) para um diretório permanente dentro dos dados do app.
///
/// No banco fica gravado só o nome do arquivo: no iPhone o caminho completo
/// da pasta do app muda a cada atualização, e um caminho absoluto guardado
/// deixaria de existir. Quem lê do banco recebe sempre o caminho utilizável,
/// montado por [resolve].
class FileStorage {
  static const _uuid = Uuid();

  /// Pasta permanente dos anexos (criada se ainda não existir).
  static Future<Directory> photosDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docsDir.path, 'photos'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<String> persistFile(String sourcePath) async {
    final dir = await photosDir();
    final destPath = p.join(dir.path, newName(sourcePath));
    await File(sourcePath).copy(destPath);
    await _discardTemporaryCopy(sourcePath);
    return destPath;
  }

  /// Nome novo e único, mantendo só uma extensão simples do original.
  static String newName(String original) {
    final ext = p.extension(baseName(original)).toLowerCase();
    return '${_uuid.v4()}${RegExp(r'^\.[a-z0-9]{1,8}$').hasMatch(ext) ? ext : ''}';
  }

  /// Último pedaço do caminho, aceitando separador de qualquer sistema.
  static String baseName(String path) => path.split(RegExp(r'[/\\]')).last;

  /// Caminho utilizável a partir do que está no banco: nome do arquivo
  /// (formato atual) ou caminho absoluto (versões até a 1.0.4).
  static String? resolve(String? stored, String photosDirPath) {
    if (stored == null || stored.isEmpty) return null;
    final name = baseName(stored);
    if (name.isEmpty || name == '.' || name == '..') return null;
    final current = p.join(photosDirPath, name);
    if (name != stored && !File(current).existsSync() && File(stored).existsSync()) {
      return stored;
    }
    return current;
  }

  /// O que gravar no banco para um caminho utilizável: só o nome, se o
  /// arquivo está na pasta de anexos.
  static String? toStored(String? path, String photosDirPath) {
    if (path == null || path.isEmpty) return null;
    final name = baseName(path);
    if (name == path || p.equals(p.dirname(path), photosDirPath)) return name;
    return File(p.join(photosDirPath, name)).existsSync() ? name : path;
  }

  /// Linha do banco com `photo_path` já utilizável pelas telas.
  static Future<Map<String, dynamic>> resolveRow(Map<String, dynamic> row) async {
    if (row['photo_path'] == null) return row;
    final dir = await photosDir();
    return {...row, 'photo_path': resolve(row['photo_path'] as String?, dir.path)};
  }

  /// Linha pronta para gravar, com `photo_path` reduzido ao nome.
  static Future<Map<String, dynamic>> storedRow(Map<String, dynamic> row) async {
    if (row['photo_path'] == null) return row;
    final dir = await photosDir();
    return {...row, 'photo_path': toStored(row['photo_path'] as String?, dir.path)};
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

  /// Câmera, galeria e seletor de arquivos deixam uma cópia no cache. Depois
  /// de guardada a definitiva, a do cache seria só mais uma cópia solta de um
  /// documento pessoal. Nunca toca em nada fora das pastas temporárias.
  static Future<void> _discardTemporaryCopy(String path) async {
    try {
      final temp = await getTemporaryDirectory();
      if (p.isWithin(temp.path, path) || p.isWithin(Directory.systemTemp.path, path)) {
        await deleteFile(path);
      }
    } catch (_) {
      // limpeza é só higiene; o sistema apaga o cache de qualquer jeito
    }
  }
}
