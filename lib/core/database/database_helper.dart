import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'renewal_defaults.dart';

class DatabaseHelper {
  static DatabaseHelper? _instance;
  static Database? _database;

  /// Versão do esquema; também vai no backup, para recusar arquivo feito por
  /// uma versão mais nova do app.
  static const schemaVersion = 5;

  DatabaseHelper._();
  static DatabaseHelper get instance => _instance ??= DatabaseHelper._();

  Future<Database> get database async => _database ??= await _initDatabase();

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'carteira_cac.db');
    return openDatabase(
      path,
      version: schemaVersion,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE weapons (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        brand TEXT NOT NULL,
        caliber TEXT NOT NULL,
        serial_number TEXT NOT NULL,
        sigma_number TEXT,
        type TEXT NOT NULL,
        photo_path TEXT,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE documents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        weapon_id INTEGER,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        issue_date TEXT,
        expiry_date TEXT,
        photo_path TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (weapon_id) REFERENCES weapons (id) ON DELETE CASCADE
      )
    ''');

    await _createV4Tables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Torna weapon_id opcional para permitir documentos pessoais (ex: CR)
      // não vinculados a uma arma específica. SQLite não suporta alterar
      // NOT NULL de uma coluna existente, então recriamos a tabela.
      await db.execute('''
        CREATE TABLE documents_new (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          weapon_id INTEGER,
          type TEXT NOT NULL,
          title TEXT NOT NULL,
          issue_date TEXT,
          expiry_date TEXT,
          photo_path TEXT,
          notes TEXT,
          created_at TEXT NOT NULL,
          FOREIGN KEY (weapon_id) REFERENCES weapons (id) ON DELETE CASCADE
        )
      ''');
      await db.execute('INSERT INTO documents_new SELECT * FROM documents');
      await db.execute('DROP TABLE documents');
      await db.execute('ALTER TABLE documents_new RENAME TO documents');
    }
    if (oldVersion < 3) {
      // Número de registro SIGMA da arma (novo campo, opcional para não
      // exigir preenchimento retroativo de quem já tinha armas cadastradas).
      await db.execute('ALTER TABLE weapons ADD COLUMN sigma_number TEXT');
    }
    if (oldVersion < 4) {
      await _createV4Tables(db);
    } else if (oldVersion < 5) {
      await _upgradeRenewalTasks(db);
    }
  }

  /// Atualiza os textos padrão antigos da lista de renovação, preservando
  /// marcações e itens da pessoa. Não altera estrutura nem outras tabelas.
  static Future<void> _upgradeRenewalTasks(DatabaseExecutor db) async {
    final rows = await db.query('renewal_tasks', orderBy: 'sort ASC, id ASC');
    final plan = RenewalDefaults.upgradePlan(rows);
    for (final entry in plan.renames.entries) {
      await db.update(
        'renewal_tasks',
        {'title': entry.value},
        where: 'id = ?',
        whereArgs: [rows[entry.key]['id']],
      );
    }
    var sort = RenewalDefaults.nextSort(rows);
    for (final title in plan.additions) {
      await db.insert('renewal_tasks', {'title': title, 'done': 0, 'sort': sort++});
    }
  }

  /// Habitualidade, controle de munição e renovação (checklist + contatos).
  static Future<void> _createV4Tables(Database db) async {
    await db.execute('''
      CREATE TABLE habituality (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        activity TEXT NOT NULL,
        club TEXT NOT NULL,
        caliber TEXT,
        shots INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ammo_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        caliber TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        entry_type TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE renewal_contacts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        role TEXT NOT NULL,
        phone TEXT,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE renewal_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        done INTEGER NOT NULL DEFAULT 0,
        sort INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await seedRenewalTasks(db);
  }

  /// Checklist padrão de renovação do CR. Também usado pelo botão
  /// "restaurar lista padrão" da tela de renovação.
  static Future<void> seedRenewalTasks(DatabaseExecutor db) async {
    final batch = db.batch();
    for (var i = 0; i < RenewalDefaults.titles.length; i++) {
      batch.insert('renewal_tasks', {'title': RenewalDefaults.titles[i], 'done': 0, 'sort': i});
    }
    await batch.commit(noResult: true);
  }
}
