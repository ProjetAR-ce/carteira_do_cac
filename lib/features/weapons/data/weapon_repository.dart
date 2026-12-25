import '../../../core/database/database_helper.dart';
import '../../../core/utils/data_changes.dart';
import '../../../core/utils/file_storage.dart';
import '../../../shared/models/weapon.dart';

class WeaponRepository {
  final _db = DatabaseHelper.instance;

  Future<List<Weapon>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('weapons', orderBy: 'created_at DESC');
    return [for (final map in maps) await _toModel(map)];
  }

  Future<Weapon?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query('weapons', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return _toModel(maps.first);
  }

  Future<int> insert(Weapon weapon) async {
    final db = await _db.database;
    final id = await db.insert('weapons', await FileStorage.storedRow(weapon.toMap()));
    DataChanges.instance.notify();
    return id;
  }

  Future<int> update(Weapon weapon) async {
    final db = await _db.database;
    final count = await db.update('weapons', await FileStorage.storedRow(weapon.toMap()),
        where: 'id = ?', whereArgs: [weapon.id]);
    DataChanges.instance.notify();
    return count;
  }

  /// Exclui a arma e, em cascata, os documentos dela no banco. Os anexos
  /// ficam a cargo de quem chama.
  Future<int> delete(int id) async {
    final db = await _db.database;
    final count = await db.delete('weapons', where: 'id = ?', whereArgs: [id]);
    DataChanges.instance.notify();
    return count;
  }

  Future<Weapon> _toModel(Map<String, dynamic> map) async =>
      Weapon.fromMap(await FileStorage.resolveRow(map));
}
