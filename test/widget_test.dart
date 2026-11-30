import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:week12/data/people_api.dart';
import 'package:week12/main.dart';

void main() {
  testWidgets('PeopleBookApp loads fixture people onto PeopleScreen', (tester) async {
    final fixture = File('test/fixtures/people.json').readAsStringSync();
    final api = PeopleApi(
      client: MockClient((_) async => http.Response(fixture, 200)),
    );

    await tester.pumpWidget(PeopleBookApp(api: api));
    await tester.pumpAndSettle();

    expect(find.text('People'), findsOneWidget);
    expect(find.text('Douglas Cruz'), findsOneWidget);
    expect(find.text('Load more (3 shown)'), findsOneWidget);
  });
}
