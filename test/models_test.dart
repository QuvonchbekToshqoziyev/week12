import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:week12/models/people_page.dart';
import 'package:week12/models/person.dart';

void main() {
  test('parses fixture into PeoplePage with 3 people, String postcode, and coordinates', () {
    final raw = File('test/fixtures/people.json').readAsStringSync();
    final json = jsonDecode(raw) as Map<String, dynamic>;

    final page = PeoplePage.fromJson(json);

    expect(page.seed, 'lab12');
    expect(page.page, 1);
    expect(page.people, hasLength(3));

    final first = page.people.first;
    expect(first.fullName, 'Douglas Cruz');
    expect(first.postcode, isA<String>());
    expect(first.postcode, '20672');
    expect(first.latitude, closeTo(87.3217, 0.0001));
    expect(first.longitude, closeTo(-113.9607, 0.0001));
    expect(first.birthday, DateTime.utc(1974, 12, 25, 11, 12, 23, 781));
    expect(first.idValue, '240-62-2170');

    expect(page.people[2].idValue, isNull);
  });

  test('parses hand-written map with int postcode and null id.value without crashing', () {
    final map = <String, dynamic>{
      'name': {'first': 'Ada', 'last': 'Lovelace'},
      'location': {
        'city': 'London',
        'country': 'United Kingdom',
        'postcode': 12345,
        'coordinates': {'latitude': '51.5072', 'longitude': '-0.1276'},
      },
      'email': 'ada@example.com',
      'login': {'uuid': 'uuid-ada-1'},
      'dob': {'date': '1815-12-10T00:00:00.000Z', 'age': 36},
      'phone': '020-555-0100',
      'id': {'name': 'NINO', 'value': null},
      'picture': {
        'thumbnail': 'https://example.com/thumb.jpg',
        'large': 'https://example.com/large.jpg',
      },
      'nat': 'GB',
    };

    final person = Person.fromJson(map);

    expect(person.postcode, '12345');
    expect(person.idValue, isNull);
    expect(person.latitude, 51.5072);
    expect(person.longitude, -0.1276);
  });
}
