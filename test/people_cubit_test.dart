import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:week12/cubit/people_cubit.dart';
import 'package:week12/data/favourites_db.dart';
import 'package:week12/data/people_api.dart';
import 'package:week12/data/settings_store.dart';

void main() {
  final fixture = File('test/fixtures/people.json').readAsStringSync();
  late SettingsStore settings;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues({'seed': 'lab12'});
    settings = SettingsStore(await SharedPreferences.getInstance());
  });

  blocTest<PeopleCubit, PeopleState>(
    'load() emits [PeopleLoading, PeopleLoaded] from MockClient',
    build: () => PeopleCubit(
      PeopleApi(client: MockClient((_) async => http.Response(fixture, 200))),
      settings,
    ),
    act: (cubit) => cubit.load(seed: 'lab12'),
    expect: () => [
      isA<PeopleLoading>(),
      isA<PeopleLoaded>()
          .having((s) => s.people.length, 'people.length', 3)
          .having((s) => s.seed, 'seed', 'lab12')
          .having((s) => s.page, 'page', 1),
    ],
  );

  blocTest<PeopleCubit, PeopleState>(
    'load() emits [PeopleLoading, PeopleError] on API failure',
    build: () => PeopleCubit(
      PeopleApi(
        client: MockClient((_) async => http.Response('{"error": "down"}', 200)),
      ),
      settings,
    ),
    act: (cubit) => cubit.load(seed: 'lab12'),
    expect: () => [
      isA<PeopleLoading>(),
      isA<PeopleError>().having((s) => s.message, 'message', 'down'),
    ],
  );

  test('load() falls back to cached_people marked offline when network fails', () async {
    final db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(db.close);

    var fail = false;
    final api = PeopleApi(
      client: MockClient((_) async {
        if (fail) throw http.ClientException('offline');
        return http.Response(fixture, 200);
      }),
    );

    final cubit = PeopleCubit(api, settings, db);
    addTearDown(cubit.close);

    await cubit.load(seed: 'lab12');
    expect(cubit.state, isA<PeopleLoaded>().having((s) => s.isOffline, 'isOffline', false));

    fail = true;
    await cubit.load(seed: 'lab12');
    expect(
      cubit.state,
      isA<PeopleLoaded>()
          .having((s) => s.isOffline, 'isOffline', true)
          .having((s) => s.people.length, 'people.length', 3),
    );
  });
}
