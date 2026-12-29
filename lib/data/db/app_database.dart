import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/expense.dart';

/// 100% on-device SQLite database. No backend, no cloud.
///
/// The main app and the lock-screen quick-voice overlay run in two separate
/// Flutter engines inside the same Android process. sqflite shares one
/// native connection per path by default, so when the overlay closed "its"
/// database it silently closed the main app's connection too and every
/// later save failed. Each engine therefore opens its own connection
/// (`singleInstance: false`), and every call reopens and retries once if
/// it finds the connection closed anyway.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  Future<Database>? _opening;

  Future<Database> get db async {
    final d = _db;
    if (d != null && d.isOpen) return d;
    return _opening ??= _open().then((v) {
      _db = v;
      _opening = null;
      return v;
    }, onError: (Object e) {
      _opening = null;
      throw e;
    });
  }

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'expenses.db');
    return openDatabase(
      path,
      version: 2,
      singleInstance: false,
      onConfigure: (db) async {
        // Wait instead of failing if the other engine is mid-write.
        await db.rawQuery('PRAGMA busy_timeout = 5000');
      },
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            amount REAL NOT NULL,
            description TEXT NOT NULL,
            category TEXT NOT NULL,
            payment_method TEXT NOT NULL DEFAULT 'UPI',
            type TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(date)');
        await _createV2(db);
      },
      onUpgrade: (db, from, _) async {
        if (from < 2) await _createV2(db);
      },
    );
  }

  /// v2: categories learned from the user's corrections, and settings.
  static Future<void> _createV2(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS learned_categories (
        phrase TEXT PRIMARY KEY,
        category TEXT NOT NULL,
        type TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  }

  /// Runs [op], and if the connection turned out to be closed, reopens it
  /// and tries once more.
  Future<T> _run<T>(Future<T> Function(Database db) op) async {
    try {
      return await op(await db);
    } on DatabaseException catch (e) {
      if (!e.isDatabaseClosedError() && !e.toString().toLowerCase().contains('closed')) rethrow;
    } on StateError {
      // "database_closed" can surface as a StateError on some versions.
    }
    _db = null;
    return op(await db);
  }

  Future<List<Expense>> all() => _run((d) async {
        final rows = await d.query('expenses', orderBy: 'date DESC, id DESC');
        return rows.map(Expense.fromMap).toList();
      });

  Future<int> insert(Expense e) => _run((d) => d.insert('expenses', e.toMap()..remove('id')));

  /// Inserts all rows in one transaction and returns their new ids.
  Future<List<int>> insertAll(List<Expense> list) => _run((d) => d.transaction((txn) async {
        return [for (final e in list) await txn.insert('expenses', e.toMap()..remove('id'))];
      }));

  Future<void> update(Expense e) =>
      _run((d) => d.update('expenses', e.toMap(), where: 'id = ?', whereArgs: [e.id]));

  Future<void> delete(int id) => _run((d) => d.delete('expenses', where: 'id = ?', whereArgs: [id]));

  Future<void> deleteAll() => _run((d) => d.delete('expenses'));

  /// Updates many rows, all or nothing.
  Future<void> updateAll(List<Expense> list) => _run((d) => d.transaction((txn) async {
        for (final e in list) {
          await txn.update('expenses', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
        }
      }));

  /// phrase -> (category, type), as taught by the user.
  Future<Map<String, (String, String)>> learned() => _run((d) async {
        final rows = await d.query('learned_categories', orderBy: 'phrase');
        return {for (final r in rows) r['phrase'] as String: (r['category'] as String, r['type'] as String)};
      });

  Future<void> learn(String phrase, String category, String type) => _run((d) => d.insert(
      'learned_categories', {'phrase': phrase, 'category': category, 'type': type},
      conflictAlgorithm: ConflictAlgorithm.replace));

  Future<void> forget(String phrase) =>
      _run((d) => d.delete('learned_categories', where: 'phrase = ?', whereArgs: [phrase]));

  Future<String?> setting(String key) => _run((d) async {
        final rows = await d.query('settings', where: 'key = ?', whereArgs: [key]);
        return rows.isEmpty ? null : rows.first['value'] as String;
      });

  Future<void> setSetting(String key, String? value) => _run((d) => value == null
      ? d.delete('settings', where: 'key = ?', whereArgs: [key])
      : d.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace));

  Future<void> close() async {
    final d = _db;
    _db = null;
    if (d != null && d.isOpen) await d.close();
  }
}
