import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/utils/data_changes.dart';
import '../../../core/utils/file_storage.dart';
import '../../backup/data/backup_service.dart';
import '../../backup/data/backup_status_service.dart';
import '../../backup/data/backup_tables.dart';

/// Apaga do aparelho tudo o que a pessoa cadastrou: registros, anexos, cópias
/// temporárias, avisos agendados e a situação do backup.
class DataWipeService {
  DataWipeService._();
  static final DataWipeService instance = DataWipeService._();

  Future<void> wipe() async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      for (final table in BackupTables.names.reversed) {
        await txn.delete(table);
      }
      await DatabaseHelper.seedRenewalTasks(txn);
    });

    final photos = await FileStorage.photosDir();
    await photos.delete(recursive: true);

    // Sobras: não impedem a exclusão, que a esta altura já aconteceu.
    try {
      // Reescreve o arquivo do banco, sem os restos das linhas apagadas.
      await db.execute('VACUUM');
      await BackupService.instance.cleanTemporaryFiles();
      await _emptyDirectory(await getTemporaryDirectory());
      await BackupStatusService.instance.clear();
    } catch (e) {
      debugPrint('Falha ao limpar sobras: $e');
    }
    DataChanges.instance.notify();
    await NotificationService.instance.rescheduleAll();
  }

  /// O cache pode ter cópias de documentos abertos ou compartilhados.
  static Future<void> _emptyDirectory(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entry in dir.list()) {
      try {
        await entry.delete(recursive: true);
      } on FileSystemException catch (e) {
        debugPrint('Falha ao apagar temporário: $e');
      }
    }
  }
}
