import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:colorme/app.dart';

void main() {
  testWidgets('ColorMe app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: ColorMeApp(),
      ),
    );

    // Verify that the app title is displayed
    expect(find.text('ColorMe'), findsOneWidget);
  });
}
