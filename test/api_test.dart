import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:week12/data/people_api.dart';
import 'package:week12/models/person.dart';

void main() {
  test('throws ApiException when API returns status 200 with error key', () async {
    final client = MockClient((_) async => http.Response('{"error": "down"}', 200));
    final api = PeopleApi(client: client);

    await expectLater(
      api.getPeople(seed: 'lab12'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'down')),
    );
  });

  test('throws ApiException on non-200 status, malformed JSON, and client error', () async {
    final serverErrorApi = PeopleApi(
      client: MockClient((_) async => http.Response('error', 503)),
    );
    await expectLater(serverErrorApi.getPeople(seed: 'lab12'), throwsA(isA<ApiException>()));

    final badJsonApi = PeopleApi(
      client: MockClient((_) async => http.Response('not json', 200)),
    );
    await expectLater(badJsonApi.getPeople(seed: 'lab12'), throwsA(isA<ApiException>()));

    final networkErrorApi = PeopleApi(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(networkErrorApi.getPeople(seed: 'lab12'), throwsA(isA<ApiException>()));

    final timeoutApi = PeopleApi(
      client: MockClient((_) async => throw TimeoutException('timeout')),
    );
    await expectLater(timeoutApi.getPeople(seed: 'lab12'), throwsA(isA<ApiException>()));
  });

  test('parses fixture response and builds expected query parameters', () async {
    late Uri captured;
    final fixture = File('test/fixtures/people.json').readAsStringSync();
    final api = PeopleApi(
      client: MockClient((req) async {
        captured = req.url;
        return http.Response(fixture, 200);
      }),
    );

    final page = await api.getPeople(
      seed: 'lab12',
      page: 2,
      results: 3,
      nats: ['us', 'gb'],
    );

    expect(page.people, hasLength(3));
    expect(captured.queryParameters['seed'], 'lab12');
    expect(captured.queryParameters['page'], '2');
    expect(captured.queryParameters['results'], '3');
    expect(captured.queryParameters['nat'], 'us,gb');
  });

  test('postFavourite posts JSON to dummyjson and returns created id', () async {
    late http.Request captured;
    final api = PeopleApi(
      client: MockClient((req) async {
        captured = req;
        return http.Response('{"id": 209}', 201);
      }),
    );

    final person = Person(
      uuid: 'u-1',
      firstName: 'Douglas',
      lastName: 'Cruz',
      email: 'douglas@example.com',
      phone: '123',
      city: 'San Jose',
      country: 'United States',
      postcode: '20672',
      nat: 'US',
      age: 51,
      birthday: DateTime.utc(1974, 12, 25),
      latitude: 87.3,
      longitude: -113.9,
      idValue: null,
      thumbnail: 't',
      picture: 'p',
    );

    final id = await api.postFavourite(person);
    expect(id, 209);
    expect(captured.method, 'POST');
    expect(captured.url.toString(), 'https://dummyjson.com/users/add');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['firstName'], 'Douglas');
    expect(body['lastName'], 'Cruz');
  });
}
