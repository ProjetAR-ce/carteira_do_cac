import '../../../core/database/database_helper.dart';
import '../../../shared/models/renewal_models.dart';

class RenewalRepository {
  final _db = DatabaseHelper.instance;

  // ---- Checklist ----

  Future<List<RenewalTask>> getTasks() async {
    final db = await _db.database;
    final maps = await db.query('renewal_tasks', orderBy: 'sort ASC, id ASC');
    return maps.map(RenewalTask.fromMap).toList();
  }

  Future<void> setDone(int id, bool done) async {
    final db = await _db.database;
    await db.update('renewal_tasks', {'done': done ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> addTask(String title) async {
    final db = await _db.database;
    final rows = await db.rawQuery('SELECT COALESCE(MAX(sort), 0) + 1 AS s FROM renewal_tasks');
    return db.insert('renewal_tasks', {'title': title, 'done': 0, 'sort': rows.first['s'] as int});
  }

  Future<void> deleteTask(int id) async {
    final db = await _db.database;
    await db.delete('renewal_tasks', where: 'id = ?', whereArgs: [id]);
  }

  /// Apaga tudo e restaura a lista padrão (desmarcada).
  Future<void> resetTasks() async {
    final db = await _db.database;
    await db.delete('renewal_tasks');
    await DatabaseHelper.seedRenewalTasks(db);
  }

  // ---- Contatos ----

  Future<List<RenewalContact>> getContacts() async {
    final db = await _db.database;
    final maps = await db.query('renewal_contacts', orderBy: 'name ASC');
    return maps.map(RenewalContact.fromMap).toList();
  }

  Future<int> insertContact(RenewalContact contact) async {
    final db = await _db.database;
    return db.insert('renewal_contacts', contact.toMap());
  }

  Future<void> deleteContact(int id) async {
    final db = await _db.database;
    await db.delete('renewal_contacts', where: 'id = ?', whereArgs: [id]);
  }
}
