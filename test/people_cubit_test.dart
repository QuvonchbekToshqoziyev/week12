import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:week12/cubit/people_cubit.dart';
import 'package:week12/data/people_api.dart';

void main() {
  final fixture = File('test/fixtures/people.json').readAsStringSync();

  blocTest<PeopleCubit, PeopleState>(
    'load() emits [PeopleLoading, PeopleLoaded] from MockClient',
    build: () => PeopleCubit(
      PeopleApi(client: MockClient((_) async => http.Response(fixture, 200))),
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
    ),
    act: (cubit) => cubit.load(seed: 'lab12'),
    expect: () => [
      isA<PeopleLoading>(),
      isA<PeopleError>().having((s) => s.message, 'message', 'down'),
    ],
  );
}
