import '../../../core/database/database_helper.dart';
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
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<List<DocumentModel>> getGeneral() async {
    final db = await _db.database;
    final maps = await db.query(
      'documents',
      where: 'weapon_id IS NULL',
      orderBy: 'created_at DESC',
    );
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<List<DocumentModel>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('documents', orderBy: 'expiry_date ASC');
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<List<DocumentModel>> getExpiringSoon(int days) async {
    final db = await _db.database;
    final cutoff = DateTime.now().add(Duration(days: days)).toIso8601String();
    final now = DateTime.now().toIso8601String();
    final maps = await db.query(
      'documents',
      where: 'expiry_date IS NOT NULL AND expiry_date >= ? AND expiry_date <= ?',
      whereArgs: [now, cutoff],
      orderBy: 'expiry_date ASC',
    );
    return maps.map(DocumentModel.fromMap).toList();
  }

  Future<int> insert(DocumentModel doc) async {
    final db = await _db.database;
    return db.insert('documents', doc.toMap());
  }

  Future<int> update(DocumentModel doc) async {
    final db = await _db.database;
    return db.update('documents', doc.toMap(), where: 'id = ?', whereArgs: [doc.id]);
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }
}
