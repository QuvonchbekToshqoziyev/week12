import 'package:flutter_test/flutter_test.dart';
import 'package:week12/main.dart';

void main() {
  testWidgets('App renders People Book placeholder', (tester) async {
    await tester.pumpWidget(const PeopleBookApp());
    expect(find.text('People Book'), findsOneWidget);
  });
}
