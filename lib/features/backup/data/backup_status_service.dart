import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/utils/data_changes.dart';
import '../../../core/utils/file_storage.dart';
import 'backup_store.dart';
import 'backup_tables.dart';

/// Situação do backup em relação ao que está cadastrado agora.
class BackupStatus {
  final DateTime? lastBackupAt;
  final bool hasData;
  final bool hasChangesSinceBackup;
  final bool shouldRemind;

  const BackupStatus({
    this.lastBackupAt,
    this.hasData = false,
    this.hasChangesSinceBackup = false,
    this.shouldRemind = false,
  });
}

/// Lembra quando foi o último backup guardado e se algo mudou desde então.
/// Guarda só datas e um resumo (hash) dos registros, num arquivo próprio.
class BackupStatusService {
  static final BackupStatusService instance = BackupStatusService();

  BackupStatusService({
    BackupStore store = const DatabaseBackupStore(),
    Future<Directory> Function() directory = getApplicationSupportDirectory,
    DateTime Function() now = DateTime.now,
  })  : _store = store,
        _directory = directory,
        _now = now;

  static const fileName = 'situacao_backup.json';
  static const snoozeDuration = Duration(days: 7);

  /// Depois de um backup, espera um dia para lembrar de novo: quem está
  /// cadastrando várias coisas em sequência não é interrompido a cada uma.
  static const quietAfterBackup = Duration(days: 1);

  final BackupStore _store;
  final Future<Directory> Function() _directory;
  final DateTime Function() _now;

  Future<BackupStatus> status() async {
    final rows = await _store.readAll();
    final saved = await _read();
    return evaluate(
      hasData: hasUserData(rows),
      fingerprint: fingerprintOf(rows),
      lastBackupAt: DateTime.tryParse('${saved['ultimo_backup']}'),
      lastFingerprint: saved['resumo'] as String?,
      snoozedUntil: DateTime.tryParse('${saved['adiado_ate']}'),
      now: _now(),
    );
  }

  @visibleForTesting
  static BackupStatus evaluate({
    required bool hasData,
    required String fingerprint,
    required DateTime? lastBackupAt,
    required String? lastFingerprint,
    required DateTime? snoozedUntil,
    required DateTime now,
  }) {
    final changed = lastBackupAt == null ? hasData : fingerprint != lastFingerprint;
    final snoozed = snoozedUntil != null && now.isBefore(snoozedUntil);
    final quiet = lastBackupAt != null && now.difference(lastBackupAt).abs() < quietAfterBackup;
    return BackupStatus(
      lastBackupAt: lastBackupAt,
      hasData: hasData,
      hasChangesSinceBackup: changed,
      shouldRemind: hasData && changed && !snoozed && !quiet,
    );
  }

  /// Adia o lembrete por [snoozeDuration].
  Future<void> snooze() async {
    await _write({...await _read(), 'adiado_ate': _now().add(snoozeDuration).toIso8601String()});
    DataChanges.instance.notify();
  }

  /// Chamado só quando o arquivo foi de fato guardado (ou restaurado).
  Future<void> markBackup({required DateTime at, required String fingerprint}) async {
    await _write({'ultimo_backup': at.toIso8601String(), 'resumo': fingerprint});
    DataChanges.instance.notify();
  }

  Future<void> clear() async => FileStorage.deleteFile((await _file()).path);

  /// A lista de renovação vem preenchida de fábrica, então sozinha não conta
  /// como dado da pessoa.
  static bool hasUserData(BackupRows rows) =>
      rows.entries.any((t) => t.key != 'renewal_tasks' && t.value.isNotEmpty);

  static String fingerprintOf(BackupRows rows) {
    final normalized = {
      for (final table in BackupTables.names)
        table: [
          for (final row in rows[table] ?? const <Map<String, Object?>>[])
            [
              for (final column in BackupTables.columnsOf(table))
                // Só o nome: o caminho até a pasta muda entre aparelhos.
                column == 'photo_path' && row[column] != null
                    ? FileStorage.baseName(row[column] as String)
                    : row[column],
            ],
        ],
    };
    return sha256.convert(utf8.encode(jsonEncode(normalized))).toString();
  }

  Future<File> _file() async => File(p.join((await _directory()).path, fileName));

  Future<Map<String, dynamic>> _read() async {
    try {
      return jsonDecode(await (await _file()).readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return {}; // nunca gravado ou ilegível: vale como "nunca fez backup"
    }
  }

  Future<void> _write(Map<String, dynamic> data) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(data), flush: true);
    await temp.rename(file.path);
  }
}
