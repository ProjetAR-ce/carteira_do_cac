import '../../../core/database/database_helper.dart';
import '../../../core/utils/data_changes.dart';
import '../../../shared/models/ammo_entry.dart';

class AmmoRepository {
  final _db = DatabaseHelper.instance;

  Future<List<AmmoEntry>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('ammo_entries', orderBy: 'date DESC, id DESC');
    return maps.map(AmmoEntry.fromMap).toList();
  }

  /// Saldo por calibre: compras somam, consumos subtraem.
  Future<Map<String, int>> getBalances() async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT caliber,
             SUM(CASE WHEN entry_type = 'COMPRA' THEN quantity ELSE -quantity END) AS balance
      FROM ammo_entries
      GROUP BY caliber
      ORDER BY caliber
    ''');
    return {
      for (final r in rows) r['caliber'] as String: (r['balance'] as int? ?? 0),
    };
  }

  Future<int> insert(AmmoEntry entry) async {
    final db = await _db.database;
    final id = await db.insert('ammo_entries', entry.toMap());
    DataChanges.instance.notify();
    return id;
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    final count = await db.delete('ammo_entries', where: 'id = ?', whereArgs: [id]);
    DataChanges.instance.notify();
    return count;
  }
}
