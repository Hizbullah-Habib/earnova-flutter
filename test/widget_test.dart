import 'package:flutter_test/flutter_test.dart';
import 'package:earnova/main.dart';

void main() {
  testWidgets(
    'EarnovaApp root builds',
    (WidgetTester tester) async {
      await tester.pumpWidget(const EarnovaApp());
      expect(find.byType(EarnovaApp), findsOneWidget);
    },
    skip: true, // Requires Firebase initialization / AuthService mock in widget tests
  );
}
