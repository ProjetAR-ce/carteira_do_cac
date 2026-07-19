import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/database/database_helper.dart';

/// Backup completo do acervo em um único arquivo `.cacbkp`, cifrado com
/// AES-256 a partir de uma senha do usuário. Contém todas as tabelas do
/// banco e as fotos/PDFs anexados — suficiente para restaurar tudo em um
/// celular novo (inclusive migrando Android ↔ iPhone).
///
/// Formato do arquivo: "CACBKP1" + salt(16) + iv(16) + AES-CBC(JSON).
class BackupService {
  static final BackupService instance = BackupService._();
  BackupService._();

  static const _magic = 'CACBKP1';
  static const _tables = [
    'weapons',
    'documents',
    'habituality',
    'ammo_entries',
    'renewal_contacts',
    'renewal_tasks',
  ];

  // ---------- Exportar ----------

  Future<File> export(String password) async {
    final db = await DatabaseHelper.instance.database;

    final tables = <String, List<Map<String, dynamic>>>{};
    final files = <String, String>{};

    for (final table in _tables) {
      final rows = await db.query(table);
      tables[table] = rows.map((row) {
        final copy = Map<String, dynamic>.from(row);
        // Anexos viram apenas o nome do arquivo; o conteúdo vai em `files`.
        final path = copy['photo_path'] as String?;
        if (path != null) {
          final name = p.basename(path);
          final f = File(path);
          if (f.existsSync()) {
            files[name] = base64Encode(f.readAsBytesSync());
            copy['photo_path'] = name;
          } else {
            copy['photo_path'] = null;
          }
        }
        return copy;
      }).toList();
    }

    final payload = jsonEncode({
      'magic': _magic,
      'version': 1,
      'created_at': DateTime.now().toIso8601String(),
      'tables': tables,
      'files': files,
    });

    final salt = _randomBytes(16);
    final iv = _randomBytes(16);
    final key = _deriveKey(password, salt);
    final encrypter = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.cbc));
    final cipher = encrypter.encryptBytes(utf8.encode(payload), iv: enc.IV(iv));

    final out = BytesBuilder()
      ..add(ascii.encode(_magic))
      ..add(salt)
      ..add(iv)
      ..add(cipher.bytes);

    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final file = File(p.join(dir.path, 'carteira_cac_$stamp.cacbkp'));
    await file.writeAsBytes(out.toBytes());
    return file;
  }

  // ---------- Importar ----------

  /// Substitui TODO o conteúdo atual pelo backup. Lança [BackupException]
  /// com mensagem amigável se o arquivo ou a senha estiverem errados.
  Future<void> import(Uint8List bytes, String password) async {
    if (bytes.length < _magic.length + 32 ||
        ascii.decode(bytes.sublist(0, _magic.length)) != _magic) {
      throw BackupException('Este arquivo não é um backup do Carteira do CAC.');
    }

    final salt = bytes.sublist(_magic.length, _magic.length + 16);
    final iv = bytes.sublist(_magic.length + 16, _magic.length + 32);
    final cipher = bytes.sublist(_magic.length + 32);

    Map<String, dynamic> data;
    try {
      final key = _deriveKey(password, Uint8List.fromList(salt));
      final encrypter = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.cbc));
      final plain = encrypter.decryptBytes(enc.Encrypted(Uint8List.fromList(cipher)), iv: enc.IV(Uint8List.fromList(iv)));
      data = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
      if (data['magic'] != _magic) throw const FormatException();
    } catch (_) {
      throw BackupException('Senha incorreta ou arquivo corrompido.');
    }

    // Restaura os anexos no diretório permanente de fotos.
    final docsDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(docsDir.path, 'photos'));
    if (!await photosDir.exists()) await photosDir.create(recursive: true);

    final pathByName = <String, String>{};
    final files = (data['files'] as Map<String, dynamic>? ?? {});
    for (final entry in files.entries) {
      final dest = File(p.join(photosDir.path, entry.key));
      await dest.writeAsBytes(base64Decode(entry.value as String));
      pathByName[entry.key] = dest.path;
    }

    final tables = data['tables'] as Map<String, dynamic>? ?? {};
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      // Ordem inversa por causa da FK documents -> weapons.
      for (final table in _tables.reversed) {
        await txn.delete(table);
      }
      for (final table in _tables) {
        final rows = (tables[table] as List? ?? const []).cast<Map<String, dynamic>>();
        for (final row in rows) {
          final copy = Map<String, dynamic>.from(row);
          final name = copy['photo_path'] as String?;
          if (name != null) copy['photo_path'] = pathByName[name];
          await txn.insert(table, copy);
        }
      }
    });
  }

  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(List.generate(length, (_) => rng.nextInt(256)));
  }

  /// Deriva a chave AES-256 da senha: SHA-256 iterado com sal (barato de
  /// computar uma vez, caro o suficiente contra força bruta casual).
  static Uint8List _deriveKey(String password, Uint8List salt) {
    var digest = sha256.convert(utf8.encode(password) + salt).bytes;
    for (var i = 0; i < 20000; i++) {
      digest = sha256.convert(digest + salt).bytes;
    }
    return Uint8List.fromList(digest);
  }
}

class BackupException implements Exception {
  final String message;
  BackupException(this.message);
  @override
  String toString() => message;
}
