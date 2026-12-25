import '../../../core/database/database_helper.dart';
import 'backup_tables.dart';

/// Acesso do backup ao banco. Separado para os testes usarem um banco em
/// memória.
abstract class BackupStore {
  Future<BackupRows> readAll();

  /// Troca o conteúdo das tabelas presentes em [tables], tudo ou nada.
  Future<void> replaceAll(BackupRows tables);
}

class DatabaseBackupStore implements BackupStore {
  const DatabaseBackupStore();

  @override
  Future<BackupRows> readAll() async {
    final db = await DatabaseHelper.instance.database;
    // Uma transação só: nada muda entre a leitura de uma tabela e outra.
    return db.transaction((txn) async => {
          for (final table in BackupTables.names)
            table: await txn.query(table, columns: BackupTables.columnsOf(table), orderBy: 'id ASC'),
        });
  }

  @override
  Future<void> replaceAll(BackupRows tables) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final present = BackupTables.names.where(tables.containsKey).toList();
      // Ordem inversa por causa da FK documents -> weapons.
      for (final table in present.reversed) {
        await txn.delete(table);
      }
      for (final table in present) {
        for (final row in tables[table]!) {
          await txn.insert(table, row);
        }
      }
    });
  }
}
