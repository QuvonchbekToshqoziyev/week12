import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:week12/data/people_api.dart';
import 'package:week12/data/settings_store.dart';
import 'package:week12/main.dart';

void main() {
  testWidgets('PeopleBookApp loads fixture people onto PeopleScreen', (tester) async {
    SharedPreferences.setMockInitialValues({'seed': 'lab12'});
    final settings = SettingsStore(await SharedPreferences.getInstance());
    final fixture = File('test/fixtures/people.json').readAsStringSync();
    final api = PeopleApi(
      client: MockClient((_) async => http.Response(fixture, 200)),
    );

    await tester.pumpWidget(PeopleBookApp(settings: settings, api: api));
    await tester.pumpAndSettle();

    expect(find.text('People'), findsOneWidget);
    expect(find.text('Douglas Cruz'), findsOneWidget);
    expect(find.text('Load more (3 shown)'), findsOneWidget);
  });
}
