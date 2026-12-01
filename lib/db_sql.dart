import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class User {
  final String email;
  final String? password;

  const User({required this.email, this.password});

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      email: map['email'] as String,
      password: (map['password'] as String),
    );
  }
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('app.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  // Для новых установок — таблица сразу с профессией
  Future<void> _createDB(Database db, int version) async {
    await db.execute(
      "INSERT INTO test (email, password) VALUES ('test@t.t', '123456')",
    );
  }

  // Для тех, у кого база уже создана старой версией — добавляем колонку
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE users ADD COLUMN profession TEXT NOT NULL DEFAULT 'Не указана'",
      );
    }
  }

  Future<bool> registerUser(String email, String password) async {
    final db = await instance.database;
    try {
      await db.insert('users', {
        'email': email,
        'password': password,
      }, conflictAlgorithm: ConflictAlgorithm.fail);
      return true;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) return false;
      rethrow;
    }
  }

  Future<User?> loginUser(String email, String password) async {
    final db = await instance.database;
    final result = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return User.fromMap(result.first);
  }

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
  }

  Future<User?> getUserById(int id) async {
    final db = await instance.database;
    final r = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return r.isEmpty ? null : User.fromMap(r.first);
  }
}
