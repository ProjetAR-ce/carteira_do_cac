import '../../../core/database/database_helper.dart';
import '../../../shared/models/weapon.dart';

class WeaponRepository {
  final _db = DatabaseHelper.instance;

  Future<List<Weapon>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('weapons', orderBy: 'created_at DESC');
    return maps.map(Weapon.fromMap).toList();
  }

  Future<Weapon?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query('weapons', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Weapon.fromMap(maps.first);
  }

  Future<int> insert(Weapon weapon) async {
    final db = await _db.database;
    return db.insert('weapons', weapon.toMap());
  }

  Future<int> update(Weapon weapon) async {
    final db = await _db.database;
    return db.update('weapons', weapon.toMap(), where: 'id = ?', whereArgs: [weapon.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('weapons', where: 'id = ?', whereArgs: [id]);
  }
}
