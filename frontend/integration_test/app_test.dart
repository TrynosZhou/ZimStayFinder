import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zimstay_finder/app.dart';
import 'package:zimstay_finder/data/local/local_database.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await LocalDatabase.instance.database;
  });

  testWidgets('auth → search → listing detail flow', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ZimStayApp()));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.text('Sign in'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'tenant@zimstay.demo',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'demo1234',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.text('Find Homes'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    final cards = find.byType(Card);
    if (cards.evaluate().isNotEmpty) {
      await tester.tap(cards.first);
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('Inquire'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
    }
  });
}
