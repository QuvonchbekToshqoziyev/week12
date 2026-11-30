import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:week12/data/favourites_db.dart';
import 'package:week12/data/people_api.dart';
import 'package:week12/data/settings_store.dart';
import 'package:week12/main.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('PeopleBookApp loads fixture, toggles favourite, opens Favourites and Settings',
      (tester) async {
    SharedPreferences.setMockInitialValues({'seed': 'lab12'});
    final settings = SettingsStore(await SharedPreferences.getInstance());
    final db = await FavouritesDb.open(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    addTearDown(db.close);

    final fixture = File('test/fixtures/people.json').readAsStringSync();
    final api = PeopleApi(
      client: MockClient((_) async => http.Response(fixture, 200)),
    );

    await tester.pumpWidget(
      PeopleBookApp(settings: settings, favouritesDb: db, api: api),
    );
    await tester.pumpAndSettle();

    expect(find.text('People'), findsOneWidget);
    expect(find.text('Douglas Cruz'), findsOneWidget);
    expect(find.text('Load more (3 shown)'), findsOneWidget);

    // Star the first person and open FavouritesScreen.
    await tester.tap(find.byIcon(Icons.star_border).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favourites'));
    await tester.pumpAndSettle();

    expect(find.text('Favourites (1)'), findsOneWidget);
    expect(find.text('Douglas Cruz'), findsOneWidget);

    // Open PersonDetailsScreen from Favourites.
    await tester.tap(find.text('Douglas Cruz'));
    await tester.pumpAndSettle();

    expect(find.text('douglas.cruz@example.com'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('POST to dummyjson.com'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('POST to dummyjson.com'), findsOneWidget);

    // Navigate back to People and open SettingsScreen.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    expect(find.text('Dark mode'), findsOneWidget);
    expect(find.text('People per page'), findsOneWidget);
    expect(find.text('Reset settings'), findsOneWidget);
  });
}
