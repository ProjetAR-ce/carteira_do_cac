import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:path/path.dart' as p;
import '../../../core/utils/file_storage.dart';
import 'backup_exception.dart';
import 'backup_tables.dart';

/// Conteúdo de um backup já decifrado e conferido.
class BackupContent {
  final DateTime? createdAt;
  final BackupRows tables;

  /// Nome do anexo no backup -> arquivo decifrado na pasta de preparo. Vazio
  /// quando a leitura foi só de conferência.
  final Map<String, String> files;
  final int fileCount;

  /// Anexos que os registros citam mas que não estão no arquivo.
  final int missingFiles;

  const BackupContent({
    required this.createdAt,
    required this.tables,
    required this.files,
    required this.fileCount,
    required this.missingFiles,
  });
}

/// Avanço de uma operação longa: anexos prontos de um total.
typedef BackupProgress = void Function(int done, int total);

/// Leitura e escrita do arquivo `.cacbkp`. Só depende de arquivos e
/// criptografia, para rodar inteiro fora da thread da interface.
///
/// Formato 2 (atual):
///
///     "CACBKP2" | iterações u32 | sal(16) | registro 0 | registro 1 | ...
///     registro = tamanho u32 | iv(16) | AES-256-CBC(conteúdo) | HMAC-SHA256(32)
///
/// O registro 0 é um JSON com as tabelas e a lista de anexos; cada um dos
/// seguintes é um anexo, na ordem da lista. Um registro por anexo mantém na
/// memória só um arquivo por vez. As chaves vêm da senha por PBKDF2; o HMAC
/// cobre cabeçalho, posição, tamanho, iv e cifra, então arquivo cortado,
/// reordenado ou alterado é recusado antes de decifrar.
///
/// Formato 1 (até a versão 1.0.4, só leitura):
/// "CACBKP1" | sal(16) | iv(16) | AES-256-CBC(JSON com anexos em base64).
class BackupCodec {
  BackupCodec._();

  static const _prefix = 'CACBKP';
  static const _magicLength = 7;
  static const _headerLength = _magicLength + 4 + 16;
  static const _macLength = 32;

  static const defaultIterations = 300000;
  static const _minIterations = 1000;
  static const _maxIterations = 5000000;

  /// Versão do formato do arquivo, sem precisar da senha.
  static int peekVersion(File file) {
    final raf = _open(file);
    try {
      final magic = String.fromCharCodes(raf.readSync(_magicLength));
      if (magic.length != _magicLength || !magic.startsWith(_prefix)) {
        throw BackupException('Este arquivo não é um backup do Carteira do CAC.');
      }
      return switch (magic[_magicLength - 1]) {
        '1' => 1,
        '2' => 2,
        _ => throw newerVersion(),
      };
    } finally {
      raf.closeSync();
    }
  }

  static BackupException newerVersion() => BackupException(
      'Este backup foi feito por uma versão mais nova do app. Atualize o Carteira do CAC e tente de novo.');

  // ---------- Escrita ----------

  /// Grava o backup em [out]. [tables] já traz em `photo_path` só o nome do
  /// anexo, e [files] diz onde está cada um.
  static void write({
    required File out,
    required String password,
    required BackupRows tables,
    required Map<String, String> files,
    required int missingFiles,
    required int schemaVersion,
    int iterations = defaultIterations,
    BackupProgress? onProgress,
  }) {
    final header = (BytesBuilder()
          ..add(ascii.encode('${_prefix}2'))
          ..add(_u32(iterations))
          ..add(_randomBytes(16)))
        .toBytes();
    final keys = _Keys.derive(password, header.sublist(_magicLength + 4), iterations);
    final entries = files.entries.toList();
    final manifest = utf8.encode(jsonEncode({
      'schema_version': schemaVersion,
      'created_at': DateTime.now().toIso8601String(),
      'missing_files': missingFiles,
      'tables': tables,
      'files': [
        for (final f in entries) {'name': f.key, 'size': File(f.value).lengthSync()},
      ],
    }));

    final raf = out.openSync(mode: FileMode.write);
    try {
      raf.writeFromSync(header);
      _writeRecord(raf, keys, header, 0, manifest);
      for (var i = 0; i < entries.length; i++) {
        _writeRecord(raf, keys, header, i + 1, File(entries[i].value).readAsBytesSync());
        onProgress?.call(i + 1, entries.length);
      }
      raf.flushSync();
    } finally {
      raf.closeSync();
    }
  }

  static void _writeRecord(
      RandomAccessFile raf, _Keys keys, Uint8List header, int index, Uint8List plain) {
    final iv = _randomBytes(16);
    final cipher = keys.cipher.encryptBytes(plain, iv: enc.IV(iv)).bytes;
    raf
      ..writeFromSync(_u32(cipher.length))
      ..writeFromSync(iv)
      ..writeFromSync(cipher)
      ..writeFromSync(keys.mac(header, index, iv, cipher));
  }

  // ---------- Leitura ----------

  /// Lê e confere o arquivo inteiro. Com [stageDir], decifra os anexos nessa
  /// pasta (com nomes próprios, nunca os do arquivo); sem ela, só confere.
  static BackupContent read({
    required File file,
    required String password,
    required int schemaVersion,
    Directory? stageDir,
    BackupProgress? onProgress,
  }) {
    if (peekVersion(file) == 1) return _readV1(file, password, stageDir, onProgress);

    final raf = _open(file);
    try {
      final total = raf.lengthSync();
      final header = raf.readSync(_headerLength);
      if (header.length != _headerLength) throw _wrongPasswordOrDamaged();
      final iterations = ByteData.sublistView(header).getUint32(_magicLength);
      if (iterations < _minIterations || iterations > _maxIterations) {
        throw _wrongPasswordOrDamaged();
      }
      final keys = _Keys.derive(password, header.sublist(_magicLength + 4), iterations);

      final manifest = _decodeJson(_readRecord(raf, total, keys, header, 0));
      if ((manifest['schema_version'] as int? ?? 0) > schemaVersion) throw newerVersion();
      final tables = BackupTables.validate(manifest['tables']);
      final listed = manifest['files'];
      if (listed is! List) throw _wrongPasswordOrDamaged();

      final staged = <String, String>{};
      final names = <String>{};
      for (var i = 0; i < listed.length; i++) {
        final entry = listed[i];
        final name = entry is Map ? entry['name'] : null;
        if (name is! String) throw _wrongPasswordOrDamaged();
        final key = FileStorage.baseName(name);
        names.add(key);
        final plain = _readRecord(raf, total, keys, header, i + 1, decrypt: stageDir != null);
        if (stageDir != null) {
          if (plain.length != entry['size']) throw _wrongPasswordOrDamaged();
          staged[key] = _stage(stageDir, key, plain);
        }
        onProgress?.call(i + 1, listed.length);
      }
      if (raf.positionSync() != total) throw _wrongPasswordOrDamaged();

      return BackupContent(
        createdAt: DateTime.tryParse('${manifest['created_at']}'),
        tables: tables,
        files: staged,
        fileCount: names.length,
        missingFiles: (manifest['missing_files'] as int? ?? 0) + _countMissing(tables, names),
      );
    } finally {
      raf.closeSync();
    }
  }

  static Uint8List _readRecord(
    RandomAccessFile raf,
    int total,
    _Keys keys,
    Uint8List header,
    int index, {
    bool decrypt = true,
  }) {
    final prefix = raf.readSync(4);
    if (prefix.length != 4) throw _wrongPasswordOrDamaged();
    final length = ByteData.sublistView(prefix).getUint32(0);
    if (length == 0 || length + 16 + _macLength > total - raf.positionSync()) {
      throw _wrongPasswordOrDamaged();
    }
    final iv = raf.readSync(16);
    final cipher = raf.readSync(length);
    final mac = raf.readSync(_macLength);
    if (!_sameBytes(mac, keys.mac(header, index, iv, cipher))) throw _wrongPasswordOrDamaged();
    if (!decrypt) return Uint8List(0);
    try {
      return Uint8List.fromList(keys.cipher.decryptBytes(enc.Encrypted(cipher), iv: enc.IV(iv)));
    } catch (_) {
      throw _wrongPasswordOrDamaged();
    }
  }

  static BackupContent _readV1(
      File file, String password, Directory? stageDir, BackupProgress? onProgress) {
    final bytes = file.readAsBytesSync();
    if (bytes.length <= _magicLength + 32) throw _wrongPasswordOrDamaged();
    final salt = bytes.sublist(_magicLength, _magicLength + 16);
    final iv = bytes.sublist(_magicLength + 16, _magicLength + 32);

    final Map<String, dynamic> data;
    try {
      final cipher = enc.Encrypter(enc.AES(enc.Key(_deriveKeyV1(password, salt)), mode: enc.AESMode.cbc));
      final plain = cipher.decryptBytes(enc.Encrypted(bytes.sublist(_magicLength + 32)), iv: enc.IV(iv));
      data = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
      if (data['magic'] != '${_prefix}1') throw const FormatException();
    } catch (_) {
      throw _wrongPasswordOrDamaged();
    }

    final tables = BackupTables.validate(data['tables']);
    final files = data['files'] ?? const <String, dynamic>{};
    if (files is! Map) throw _wrongPasswordOrDamaged();
    final staged = <String, String>{};
    final names = <String>{};
    var done = 0;
    for (final entry in files.entries) {
      final key = FileStorage.baseName('${entry.key}');
      final Uint8List content;
      try {
        content = base64Decode(entry.value as String);
      } catch (_) {
        throw _wrongPasswordOrDamaged();
      }
      names.add(key);
      if (stageDir != null) staged[key] = _stage(stageDir, key, content);
      onProgress?.call(++done, files.length);
    }
    return BackupContent(
      createdAt: DateTime.tryParse('${data['created_at']}'),
      tables: tables,
      files: staged,
      fileCount: names.length,
      missingFiles: _countMissing(tables, names),
    );
  }

  static String _stage(Directory dir, String name, Uint8List content) {
    final file = File(p.join(dir.path, FileStorage.newName(name)));
    file.writeAsBytesSync(content);
    return file.path;
  }

  static int _countMissing(BackupRows tables, Set<String> names) => [
        for (final rows in tables.values)
          for (final row in rows)
            if (row['photo_path'] != null && !names.contains(row['photo_path'])) row,
      ].length;

  static Map<String, dynamic> _decodeJson(Uint8List bytes) {
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw _wrongPasswordOrDamaged();
    }
  }

  static BackupException _wrongPasswordOrDamaged() =>
      BackupException('Senha incorreta ou arquivo danificado. Seus dados atuais não foram alterados.');

  static RandomAccessFile _open(File file) {
    try {
      return file.openSync();
    } on FileSystemException {
      throw BackupException('Não foi possível abrir o arquivo escolhido.');
    }
  }

  // ---------- Criptografia ----------

  static Uint8List _u32(int value) => Uint8List(4)..buffer.asByteData().setUint32(0, value);

  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(List.generate(length, (_) => rng.nextInt(256)));
  }

  static bool _sameBytes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// PBKDF2-HMAC-SHA256 (RFC 8018) para uma saída de 32 bytes, que é um único
  /// bloco do SHA-256.
  static Uint8List pbkdf2(List<int> password, List<int> salt, int iterations) {
    final hmac = Hmac(sha256, password);
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < 32; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  /// Derivação do formato 1: SHA-256 iterado com sal.
  static Uint8List _deriveKeyV1(String password, Uint8List salt) {
    var digest = sha256.convert(utf8.encode(password) + salt).bytes;
    for (var i = 0; i < 20000; i++) {
      digest = sha256.convert(digest + salt).bytes;
    }
    return Uint8List.fromList(digest);
  }
}

/// Chaves de cifra e de autenticação, separadas, a partir da senha.
class _Keys {
  final enc.Encrypter cipher;
  final Hmac _hmac;
  _Keys._(this.cipher, this._hmac);

  factory _Keys.derive(String password, Uint8List salt, int iterations) {
    final expand = Hmac(sha256, BackupCodec.pbkdf2(utf8.encode(password), salt, iterations));
    final cipherKey = Uint8List.fromList(expand.convert(ascii.encode('cifra')).bytes);
    return _Keys._(
      enc.Encrypter(enc.AES(enc.Key(cipherKey), mode: enc.AESMode.cbc)),
      Hmac(sha256, expand.convert(ascii.encode('autenticacao')).bytes),
    );
  }

  List<int> mac(Uint8List header, int index, Uint8List iv, Uint8List cipher) {
    late Digest digest;
    final input = _hmac.startChunkedConversion(
      ChunkedConversionSink<Digest>.withCallback((d) => digest = d.single),
    );
    input
      ..add(header)
      ..add(BackupCodec._u32(index))
      ..add(BackupCodec._u32(cipher.length))
      ..add(iv)
      ..add(cipher)
      ..close();
    return digest.bytes;
  }
}
