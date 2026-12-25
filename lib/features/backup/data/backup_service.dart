import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/database/renewal_defaults.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/utils/data_changes.dart';
import '../../../core/utils/file_storage.dart';
import 'backup_codec.dart';
import 'backup_exception.dart';
import 'backup_status_service.dart';
import 'backup_store.dart';
import 'backup_tables.dart';

export 'backup_exception.dart';

/// Backup pronto, já reaberto e conferido, à espera de ser guardado.
class BackupFile {
  final File file;
  final int attachments;

  /// Anexos cadastrados cujo arquivo não existe mais neste aparelho.
  final int missingAttachments;

  /// Retrato dos dados no momento da cópia, para saber depois se mudaram.
  final String fingerprint;
  final DateTime createdAt;

  const BackupFile({
    required this.file,
    required this.attachments,
    required this.missingAttachments,
    required this.fingerprint,
    required this.createdAt,
  });
}

/// Backup decifrado e conferido, com anexos numa pasta de preparo. Nada do
/// acervo atual foi tocado até [BackupService.commitRestore].
class PreparedRestore {
  final BackupContent content;
  final Directory stageDir;
  const PreparedRestore(this.content, this.stageDir);

  int get weapons => content.tables['weapons']!.length;
  int get documents => content.tables['documents']!.length;
}

/// Backup completo do acervo em um único arquivo `.cacbkp`, cifrado com a
/// senha da pessoa: todas as tabelas do banco e todas as fotos e PDFs. Serve
/// para restaurar tudo em outro celular, inclusive entre Android e iPhone.
class BackupService {
  static final BackupService instance = BackupService();

  BackupService({
    BackupStore store = const DatabaseBackupStore(),
    Future<Directory> Function() photosDir = FileStorage.photosDir,
    Future<Directory> Function() tempDir = getTemporaryDirectory,
    this.statusService,
    this.iterations = BackupCodec.defaultIterations,
  })  : _store = store,
        _photosDir = photosDir,
        _tempDir = tempDir;

  static const minPasswordLength = 8;
  static const extension = '.cacbkp';

  final BackupStore _store;
  final Future<Directory> Function() _photosDir;
  final Future<Directory> Function() _tempDir;
  final BackupStatusService? statusService;
  final int iterations;

  BackupStatusService get _status => statusService ?? BackupStatusService.instance;

  // ---------- Criar ----------

  /// Gera o arquivo numa pasta temporária e o reabre para conferir. Quem
  /// chama deve guardá-lo e depois usar [discard].
  Future<BackupFile> create(String password, {BackupProgress? onProgress}) async {
    if (password.length < minPasswordLength) {
      throw BackupException('A senha precisa ter pelo menos $minPasswordLength caracteres.');
    }
    await cleanTemporaryFiles();
    final photos = (await _photosDir()).path;
    final original = await _store.readAll();

    final files = <String, String>{};
    var missing = 0;
    final tables = <String, List<Map<String, Object?>>>{};
    for (final MapEntry(key: table, value: rows) in original.entries) {
      tables[table] = [];
      for (final row in rows) {
        final copy = Map<String, Object?>.from(row);
        final path = FileStorage.resolve(copy['photo_path'] as String?, photos);
        if (path != null) {
          final name = FileStorage.baseName(path);
          if (File(path).existsSync()) {
            files[name] = path;
            copy['photo_path'] = name;
          } else {
            copy['photo_path'] = null;
            missing++;
          }
        }
        tables[table]!.add(copy);
      }
    }

    final now = DateTime.now();
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(now);
    final out = File(p.join((await _tempDir()).path, 'carteira_cac_$stamp$extension'));
    try {
      await _writeAndVerify(
        out: out,
        password: password,
        tables: tables,
        files: files,
        missing: missing,
        iterations: iterations,
        onProgress: onProgress,
      );
    } catch (e) {
      await FileStorage.deleteFile(out.path);
      throw _friendly(e, 'Não foi possível criar o backup.');
    }
    return BackupFile(
      file: out,
      attachments: files.length,
      missingAttachments: missing,
      fingerprint: BackupStatusService.fingerprintOf(original),
      createdAt: now,
    );
  }

  static Future<void> _writeAndVerify({
    required File out,
    required String password,
    required BackupRows tables,
    required Map<String, String> files,
    required int missing,
    required int iterations,
    required BackupProgress? onProgress,
  }) {
    return _inIsolate(onProgress, (report) {
      BackupCodec.write(
        out: out,
        password: password,
        tables: tables,
        files: files,
        missingFiles: missing,
        schemaVersion: DatabaseHelper.schemaVersion,
        iterations: iterations,
        onProgress: report,
      );
      // Reabre do disco com a mesma senha antes de dizer que deu certo:
      // decifra os registros e confere a autenticação de cada anexo.
      final check = BackupCodec.read(
        file: out,
        password: password,
        schemaVersion: DatabaseHelper.schemaVersion,
      );
      if (check.fileCount != files.length ||
          check.tables.entries.any((t) => t.value.length != tables[t.key]!.length)) {
        throw BackupException('O arquivo gerado não passou na conferência. Tente de novo.');
      }
    });
  }

  /// Registra que o arquivo foi mesmo guardado pela pessoa.
  Future<void> markSaved(BackupFile backup) =>
      _status.markBackup(at: backup.createdAt, fingerprint: backup.fingerprint);

  Future<void> discard(BackupFile backup) => FileStorage.deleteFile(backup.file.path);

  // ---------- Restaurar ----------

  /// Recusa na hora um arquivo que não é backup ou é de versão mais nova.
  Future<void> checkFile(File file) async => BackupCodec.peekVersion(file);

  /// Decifra e confere tudo, sem tocar nos dados atuais. Termine com
  /// [commitRestore] ou [cancelRestore].
  Future<PreparedRestore> prepareRestore(File file, String password, {BackupProgress? onProgress}) async {
    final stage = await _stageDir();
    try {
      if (await stage.exists()) await stage.delete(recursive: true);
      await stage.create(recursive: true);
      final content = await _readInIsolate(file, password, stage, onProgress);
      return PreparedRestore(content, stage);
    } catch (e) {
      await _deleteDir(stage);
      throw _friendly(e, 'Não foi possível ler o backup. Seus dados atuais não foram alterados.');
    }
  }

  static Future<BackupContent> _readInIsolate(
          File file, String password, Directory stage, BackupProgress? onProgress) =>
      _inIsolate(
        onProgress,
        (report) => BackupCodec.read(
          file: file,
          password: password,
          schemaVersion: DatabaseHelper.schemaVersion,
          stageDir: stage,
          onProgress: report,
        ),
      );

  Future<void> cancelRestore(PreparedRestore prepared) => _deleteDir(prepared.stageDir);

  /// Troca o acervo atual pelo do backup. Os anexos entram com nomes novos,
  /// sem sobrescrever nenhum; se o banco recusar, eles saem e tudo continua
  /// como estava. Os anexos antigos só são apagados depois.
  Future<void> commitRestore(PreparedRestore prepared) async {
    final photos = (await _photosDir()).path;
    final moved = <String>[];
    final BackupRows previous;
    final BackupRows restored;
    try {
      previous = await _store.readAll();
      final storedNames = <String, String>{};
      for (final MapEntry(key: name, value: path) in prepared.content.files.entries) {
        final stored = p.basename(path);
        final dest = p.join(photos, stored);
        await File(path).rename(dest);
        moved.add(dest);
        storedNames[name] = stored;
      }
      restored = {
        for (final MapEntry(key: table, value: rows) in prepared.content.tables.entries)
          table: [
            for (final row in rows)
              if (row['photo_path'] == null) row else {...row, 'photo_path': storedNames[row['photo_path']]},
          ],
      };
      final tasks = restored['renewal_tasks'];
      if (tasks != null) restored['renewal_tasks'] = RenewalDefaults.upgradeRows(tasks);
      await _store.replaceAll(restored);
    } catch (e) {
      for (final path in moved) {
        await FileStorage.deleteFile(path);
      }
      await _deleteDir(prepared.stageDir);
      throw _friendly(e, 'Não foi possível restaurar. Seus dados atuais não foram alterados.');
    }

    for (final rows in previous.values) {
      for (final row in rows) {
        final path = FileStorage.resolve(row['photo_path'] as String?, photos);
        if (path != null && !moved.contains(path)) await FileStorage.deleteFile(path);
      }
    }
    await _deleteDir(prepared.stageDir);
    try {
      await _status.markBackup(
        at: prepared.content.createdAt ?? DateTime.now(),
        fingerprint: BackupStatusService.fingerprintOf(await _store.readAll()),
      );
    } catch (e) {
      debugPrint('Falha ao registrar a situação do backup: $e');
    }
    DataChanges.instance.notify();
    await NotificationService.instance.rescheduleAll();
  }

  // ---------- Apoio ----------

  /// Apaga sobras de operações interrompidas.
  Future<void> cleanTemporaryFiles() async {
    await _deleteDir(await _stageDir());
    final temp = await _tempDir();
    if (!await temp.exists()) return;
    await for (final entry in temp.list()) {
      if (entry is File && entry.path.endsWith(extension)) await FileStorage.deleteFile(entry.path);
    }
  }

  /// Ao lado da pasta de anexos, para que mover para lá seja só renomear.
  Future<Directory> _stageDir() async =>
      Directory(p.join((await _photosDir()).parent.path, 'restauracao_em_andamento'));

  static Future<void> _deleteDir(Directory dir) async {
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } on FileSystemException catch (e) {
      debugPrint('Falha ao limpar pasta de preparo: $e');
    }
  }

  static BackupException _friendly(Object error, String fallback) {
    debugPrint('Backup: $error');
    if (error is BackupException) return error;
    if (error is FileSystemException) {
      return BackupException('$fallback Confira se há espaço livre no celular e tente de novo.');
    }
    return BackupException(fallback);
  }

  /// Roda [work] fora da thread da interface, repassando o avanço.
  static Future<T> _inIsolate<T>(BackupProgress? onProgress, T Function(BackupProgress) work) async {
    final port = ReceivePort();
    port.listen((message) {
      final (done, total) = message as (int, int);
      onProgress?.call(done, total);
    });
    try {
      return await _run(port.sendPort, work);
    } finally {
      port.close();
    }
  }

  // Separado para que o isolate capture só a porta e o trabalho.
  static Future<T> _run<T>(SendPort port, T Function(BackupProgress) work) =>
      Isolate.run(() => work((done, total) => port.send((done, total))));
}
