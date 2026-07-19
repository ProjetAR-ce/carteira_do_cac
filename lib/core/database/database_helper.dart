import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static DatabaseHelper? _instance;
  static Database? _database;

  DatabaseHelper._();
  static DatabaseHelper get instance => _instance ??= DatabaseHelper._();

  Future<Database> get database async => _database ??= await _initDatabase();

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'carteira_cac.db');
    return openDatabase(
      path,
      version: 3,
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
  }
}
