import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:week12/data/favourites_db.dart';
import 'package:week12/models/person.dart';

Person _samplePerson({
  required String uuid,
  required String firstName,
  required String lastName,
  String nat = 'US',
  int age = 30,
  String? idValue = 'ID-1',
}) =>
    Person(
      uuid: uuid,
      firstName: firstName,
      lastName: lastName,
      email: '$firstName@example.com'.toLowerCase(),
      phone: '555-0100',
      city: 'Austin',
      country: 'United States',
      postcode: '78701',
      nat: nat,
      age: age,
      birthday: DateTime.utc(1995, 5, 1),
      latitude: 30.2672,
      longitude: -97.7431,
      idValue: idValue,
      thumbnail: 'https://example.com/thumb.jpg',
      picture: 'https://example.com/large.jpg',
    );

void main() {
  late FavouritesDb db;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('all() returns newest first and re-adding keeps count at 2', () async {
    final older = _samplePerson(uuid: 'u-1', firstName: 'Alice', lastName: 'Ng');
    final newer = _samplePerson(uuid: 'u-2', firstName: 'Bob', lastName: 'Lee');

    await db.add(older, savedAt: 1000);
    await db.add(newer, savedAt: 2000);
    await db.add(older, savedAt: 3000);

    expect(await db.count(), 2);
    final list = await db.all();
    expect(list.map((p) => p.uuid).toList(), ['u-1', 'u-2']);
  });

  test('after remove(), isFavourite returns false', () async {
    final person = _samplePerson(uuid: 'u-3', firstName: 'Cara', lastName: 'Fox');
    await db.add(person, savedAt: 1000);
    expect(await db.isFavourite('u-3'), isTrue);

    await db.remove('u-3');
    expect(await db.isFavourite('u-3'), isFalse);
    expect(await db.count(), 0);
  });

  test("search() safely handles quotes like O'Brien via whereArgs", () async {
    final obrien = _samplePerson(
      uuid: 'u-4',
      firstName: 'Liam',
      lastName: "O'Brien",
      idValue: null,
    );
    await db.add(obrien, savedAt: 1000);

    final matches = await db.search("O'Brien");
    expect(matches, hasLength(1));
    expect(matches.first.lastName, "O'Brien");
    expect(matches.first.idValue, isNull);
  });

  test('stats() computes AVG(age) and GROUP BY nat in SQL', () async {
    await db.add(
      _samplePerson(uuid: 's-1', firstName: 'A', lastName: 'One', nat: 'US', age: 20),
      savedAt: 1000,
    );
    await db.add(
      _samplePerson(uuid: 's-2', firstName: 'B', lastName: 'Two', nat: 'US', age: 40),
      savedAt: 2000,
    );
    await db.add(
      _samplePerson(uuid: 's-3', firstName: 'C', lastName: 'Three', nat: 'GB', age: 60),
      savedAt: 3000,
    );

    final stats = await db.stats();
    expect(stats.averageAge, closeTo(40.0, 0.01));
    expect(stats.byNat['US'], 2);
    expect(stats.byNat['GB'], 1);
  });

  test('saveCache and loadCache store offline batch in transaction', () async {
    final p1 = _samplePerson(uuid: 'c-1', firstName: 'Cached', lastName: 'One');
    final p2 = _samplePerson(uuid: 'c-2', firstName: 'Cached', lastName: 'Two');

    await db.saveCache([p1, p2]);
    final loaded = await db.loadCache();
    expect(loaded.map((e) => e.uuid), containsAll(['c-1', 'c-2']));

    await db.saveCache([p2]);
    final replaced = await db.loadCache();
    expect(replaced.map((e) => e.uuid).toList(), ['c-2']);
  });

  test('onUpgrade from v1 to v2 preserves existing rows and adds note', () async {
    final tempDir = Directory.systemTemp.createTempSync('people_book_mig_');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final dbPath = p.join(tempDir.path, 'mig.db');

    final v1 = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (rawDb, _) => rawDb.execute('''
          CREATE TABLE favourites (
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
            saved_at INTEGER NOT NULL
          )
        '''),
      ),
    );
    await v1.insert('favourites', {
      'uuid': 'v1-row',
      'first_name': 'Legacy',
      'last_name': 'User',
      'email': 'legacy@example.com',
      'phone': '123',
      'city': 'Leeds',
      'country': 'United Kingdom',
      'postcode': 'LS1 1AA',
      'nat': 'GB',
      'age': 42,
      'birthday': DateTime.utc(1984, 1, 1).toIso8601String(),
      'latitude': 53.8,
      'longitude': -1.5,
      'id_value': null,
      'thumbnail': 'https://example.com/t.jpg',
      'picture': 'https://example.com/p.jpg',
      'saved_at': 12345,
    });
    await v1.close();

    final migrated = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: dbPath,
    );
    addTearDown(migrated.close);

    expect(await migrated.count(), 1);
    await migrated.updateNote('v1-row', 'Kept across v2 upgrade');
    final rows = await migrated.all();
    expect(rows.single.firstName, 'Legacy');
    expect(rows.single.note, 'Kept across v2 upgrade');
  });
}
