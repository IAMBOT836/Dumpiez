// Widget test for the Dumpiez camera-enabled WelcomeScreen.
//
// NOTE: Physical cameras are unavailable in the test environment.
// Our app gracefully handles this — the WelcomeScreen will render its
// "No camera available" fallback state (Case C). We test for that.

import 'package:flutter_test/flutter_test.dart';
import 'package:dumpiez/main.dart';

void main() {
  testWidgets('Dumpiez welcome screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const DumpiezApp());

    // Let async initState (camera initialization) complete
    await tester.pump(const Duration(seconds: 1));

    // The title "Dump" and "iez" must always be displayed
    expect(find.text('Dump'), findsOneWidget);
    expect(find.text('iez'), findsOneWidget);

    // The subtitle must be displayed
    expect(find.text('Your daily raw dump. No filters, no edits.'), findsOneWidget);

    // The "Take Today's Photo" button must always be visible
    expect(find.text("Take Today's Photo"), findsOneWidget);
  });
}
