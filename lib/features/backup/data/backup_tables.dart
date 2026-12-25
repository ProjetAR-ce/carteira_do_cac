import '../../../core/utils/file_storage.dart';
import 'backup_exception.dart';

enum _Type { integer, text, date }

typedef _Column = ({_Type type, bool required});

typedef BackupRows = Map<String, List<Map<String, Object?>>>;

/// O que entra no backup, coluna por coluna, e a conferência do que vem de um
/// arquivo antes de qualquer linha chegar ao banco.
class BackupTables {
  BackupTables._();

  static const _id = (type: _Type.integer, required: false);
  static const _int = (type: _Type.integer, required: true);
  static const _text = (type: _Type.text, required: true);
  static const _optText = (type: _Type.text, required: false);
  static const _date = (type: _Type.date, required: true);
  static const _optDate = (type: _Type.date, required: false);

  /// Todas as tabelas do banco. `weapons` vem antes de `documents` por causa
  /// da chave estrangeira.
  static const Map<String, Map<String, _Column>> _schema = {
    'weapons': {
      'id': _id,
      'name': _text,
      'brand': _text,
      'caliber': _text,
      'serial_number': _text,
      'sigma_number': _optText,
      'type': _text,
      'photo_path': _optText,
      'notes': _optText,
      'created_at': _date,
    },
    'documents': {
      'id': _id,
      'weapon_id': (type: _Type.integer, required: false),
      'type': _text,
      'title': _text,
      'issue_date': _optDate,
      'expiry_date': _optDate,
      'photo_path': _optText,
      'notes': _optText,
      'created_at': _date,
    },
    'habituality': {
      'id': _id,
      'date': _date,
      'activity': _text,
      'club': _text,
      'caliber': _optText,
      'shots': _int,
      'notes': _optText,
      'created_at': _date,
    },
    'ammo_entries': {
      'id': _id,
      'date': _date,
      'caliber': _text,
      'quantity': _int,
      'entry_type': _text,
      'notes': _optText,
      'created_at': _date,
    },
    'renewal_contacts': {
      'id': _id,
      'name': _text,
      'role': _text,
      'phone': _optText,
      'notes': _optText,
      'created_at': _date,
    },
    'renewal_tasks': {
      'id': _id,
      'title': _text,
      'done': _int,
      'sort': _int,
    },
  };

  static List<String> get names => _schema.keys.toList();

  static List<String> columnsOf(String table) => _schema[table]!.keys.toList();

  /// Confere e limpa as tabelas lidas de um arquivo. Lança [BackupException]
  /// se algo não puder ser gravado ou lido depois pelo app. Tabela ausente no
  /// arquivo fica ausente no resultado (o conteúdo atual dela é mantido).
  static BackupRows validate(Object? raw) {
    if (raw is! Map || raw['weapons'] is! List || raw['documents'] is! List) throw _damaged();
    final result = <String, List<Map<String, Object?>>>{};
    for (final MapEntry(key: table, value: columns) in _schema.entries) {
      final rows = raw[table];
      if (rows == null) continue;
      if (rows is! List) throw _damaged();
      final ids = <int>{};
      result[table] = [
        for (final row in rows)
          if (row is Map) _validateRow(row, columns, ids) else throw _damaged(),
      ];
    }
    // Documento apontando para arma inexistente vira documento avulso, em vez
    // de derrubar a restauração inteira.
    final weaponIds = {for (final w in result['weapons']!) w['id']};
    for (final doc in result['documents']!) {
      if (!weaponIds.contains(doc['weapon_id'])) doc['weapon_id'] = null;
    }
    return result;
  }

  static Map<String, Object?> _validateRow(Map row, Map<String, _Column> columns, Set<int> ids) {
    final clean = <String, Object?>{};
    for (final MapEntry(key: name, value: column) in columns.entries) {
      final value = row[name];
      if (value == null) {
        if (column.required) throw _damaged();
        clean[name] = null;
        continue;
      }
      final valid = switch (column.type) {
        _Type.integer => value is int,
        _Type.text => value is String,
        _Type.date => value is String && DateTime.tryParse(value) != null,
      };
      if (!valid) throw _damaged();
      clean[name] = name == 'photo_path' ? FileStorage.baseName(value as String) : value;
    }
    final id = clean['id'] as int?;
    if (id == null) {
      clean.remove('id');
    } else if (id <= 0 || !ids.add(id)) {
      throw _damaged();
    }
    return clean;
  }

  static BackupException _damaged() =>
      BackupException('O arquivo de backup está danificado. Seus dados atuais não foram alterados.');
}
