import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/person.dart';

class FavouritesStats {
  const FavouritesStats({
    required this.averageAge,
    required this.byNat,
  });

  final double? averageAge;
  final Map<String, int> byNat;
}

class FavouritesDb {
  FavouritesDb(this._db);

  final Database _db;

  static const _table = 'favourites';
  static const _cacheTable = 'cached_people';

  static String _personColumnsSql({bool withSavedAt = true}) => '''
    uuid TEXT PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT NOT NULL,
    phone TEXT NOT NULL,
    city TEXT NOT NULL,
    country TEXT NOT NULL,
    postcode TEXT NOT NULL,
    nat TEXT NOT NULL,
    age INTEGER NOT NULL,
    birthday TEXT NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    id_value TEXT,
    thumbnail TEXT NOT NULL,
    picture TEXT NOT NULL,
    ${withSavedAt ? 'saved_at INTEGER NOT NULL,' : ''}
    note TEXT
  ''';

  static Future<FavouritesDb> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      path ?? join(await f.getDatabasesPath(), 'people_book.db'),
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE $_table (${_personColumnsSql(withSavedAt: true)})',
          );
          await db.execute(
            'CREATE TABLE $_cacheTable (${_personColumnsSql(withSavedAt: false)})',
          );
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE $_table ADD COLUMN note TEXT');
            await db.execute(
              'CREATE TABLE IF NOT EXISTS $_cacheTable (${_personColumnsSql(withSavedAt: false)})',
            );
          }
        },
      ),
    );
    return FavouritesDb(db);
  }

  Future<void> add(Person person, {int? savedAt}) => _db.insert(
        _table,
        {
          ...person.toMap(),
          'saved_at': savedAt ?? DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<List<Person>> all() async {
    final rows = await _db.query(_table, orderBy: 'saved_at DESC');
    return rows.map(Person.fromMap).toList();
  }

  Future<void> remove(String uuid) =>
      _db.delete(_table, where: 'uuid = ?', whereArgs: [uuid]);

  Future<bool> isFavourite(String uuid) async {
    final rows = await _db.query(
      _table,
      columns: ['uuid'],
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> count() async {
    final rows = await _db.rawQuery('SELECT COUNT(*) FROM $_table');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<List<Person>> search(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return all();
    final pattern = '%$trimmed%';
    final rows = await _db.query(
      _table,
      where: 'first_name LIKE ? OR last_name LIKE ?',
      whereArgs: [pattern, pattern],
      orderBy: 'saved_at DESC',
    );
    return rows.map(Person.fromMap).toList();
  }

  Future<void> updateNote(String uuid, String? note) => _db.update(
        _table,
        {'note': note},
        where: 'uuid = ?',
        whereArgs: [uuid],
      );

  Future<FavouritesStats> stats() async {
    final avgRows = await _db.rawQuery(
      'SELECT AVG(age) AS avg_age FROM $_table',
    );
    final avgVal = avgRows.first['avg_age'] as num?;

    final groupRows = await _db.rawQuery(
      'SELECT nat, COUNT(*) AS cnt FROM $_table GROUP BY nat ORDER BY cnt DESC, nat ASC',
    );
    final byNat = <String, int>{
      for (final row in groupRows)
        row['nat'] as String: (row['cnt'] as num).toInt(),
    };

    return FavouritesStats(
      averageAge: avgVal?.toDouble(),
      byNat: byNat,
    );
  }

  Future<void> saveCache(List<Person> people) => _db.transaction((txn) async {
        final batch = txn.batch();
        batch.delete(_cacheTable);
        for (final person in people) {
          batch.insert(
            _cacheTable,
            person.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });

  Future<List<Person>> loadCache() async {
    final rows = await _db.query(_cacheTable);
    return rows.map(Person.fromMap).toList();
  }

  Future<void> close() => _db.close();
}
