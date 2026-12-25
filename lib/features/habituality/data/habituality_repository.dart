import '../../../core/database/database_helper.dart';
import '../../../core/utils/data_changes.dart';
import '../../../shared/models/habituality_entry.dart';

class HabitualityRepository {
  final _db = DatabaseHelper.instance;

  Future<List<HabitualityEntry>> getByYear(int year) async {
    final db = await _db.database;
    final maps = await db.query(
      'habituality',
      where: 'date >= ? AND date < ?',
      whereArgs: ['$year-01-01', '${year + 1}-01-01'],
      orderBy: 'date DESC',
    );
    return maps.map(HabitualityEntry.fromMap).toList();
  }

  Future<List<int>> getYears() async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      "SELECT DISTINCT substr(date, 1, 4) AS y FROM habituality ORDER BY y DESC",
    );
    return rows.map((r) => int.parse(r['y'] as String)).toList();
  }

  Future<int> countForYear(int year) async {
    final db = await _db.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM habituality WHERE date >= ? AND date < ?',
      ['$year-01-01', '${year + 1}-01-01'],
    );
    return rows.first['c'] as int? ?? 0;
  }

  Future<int> insert(HabitualityEntry entry) async {
    final db = await _db.database;
    final id = await db.insert('habituality', entry.toMap());
    DataChanges.instance.notify();
    return id;
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    final count = await db.delete('habituality', where: 'id = ?', whereArgs: [id]);
    DataChanges.instance.notify();
    return count;
  }
}
