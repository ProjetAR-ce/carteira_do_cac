import '../../../core/database/database_helper.dart';
import '../../../core/utils/civil_date.dart';
import '../../../core/utils/data_changes.dart';
import '../../../core/utils/file_storage.dart';
import '../../../shared/models/document_model.dart';

class DocumentRepository {
  final _db = DatabaseHelper.instance;

  Future<List<DocumentModel>> getByWeapon(int weaponId) async {
    final db = await _db.database;
    final maps = await db.query(
      'documents',
      where: 'weapon_id = ?',
      whereArgs: [weaponId],
      orderBy: 'created_at DESC',
    );
    return _toModels(maps);
  }

  Future<List<DocumentModel>> getGeneral() async {
    final db = await _db.database;
    final maps = await db.query(
      'documents',
      where: 'weapon_id IS NULL',
      orderBy: 'created_at DESC',
    );
    return _toModels(maps);
  }

  Future<List<DocumentModel>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('documents', orderBy: 'expiry_date ASC');
    return _toModels(maps);
  }

  /// Documentos que vencem em até [days] dias, incluindo os já vencidos (os
  /// mais atrasados primeiro).
  Future<List<DocumentModel>> getExpiringSoon(int days) async {
    final db = await _db.database;
    final firstDayOut = CivilDate.shift(DateTime.now(), days + 1);
    final maps = await db.query(
      'documents',
      where: 'expiry_date IS NOT NULL AND expiry_date < ?',
      whereArgs: [firstDayOut.toIso8601String()],
      orderBy: 'expiry_date ASC',
    );
    return _toModels(maps);
  }

  Future<DocumentModel?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query('documents', where: 'id = ?', whereArgs: [id]);
    return maps.isEmpty ? null : (await _toModels(maps)).first;
  }

  Future<int> insert(DocumentModel doc) async {
    final db = await _db.database;
    final id = await db.insert('documents', await FileStorage.storedRow(doc.toMap()));
    DataChanges.instance.notify();
    return id;
  }

  Future<int> update(DocumentModel doc) async {
    final db = await _db.database;
    final count = await db.update('documents', await FileStorage.storedRow(doc.toMap()),
        where: 'id = ?', whereArgs: [doc.id]);
    DataChanges.instance.notify();
    return count;
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    final count = await db.delete('documents', where: 'id = ?', whereArgs: [id]);
    DataChanges.instance.notify();
    return count;
  }

  Future<List<DocumentModel>> _toModels(List<Map<String, dynamic>> maps) async => [
        for (final map in maps) DocumentModel.fromMap(await FileStorage.resolveRow(map)),
      ];
}
