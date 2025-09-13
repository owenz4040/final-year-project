// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:looker/app.dart';

void main() {
  // Set up test environment
  setUpAll(() async {
    // Load environment variables for testing
    TestWidgetsFlutterBinding.ensureInitialized();
    await dotenv.load(fileName: ".env");
  });

  testWidgets('Looker app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const LookerApp());

    // Verify that the app loads and shows expected content
    // The app should navigate to WelcomeScreen initially
    expect(find.byType(MaterialApp), findsOneWidget);
    
    // Wait for any async operations to complete
    await tester.pumpAndSettle();
    
    // The app should be running without crashes
    expect(tester.takeException(), isNull);
  });

  testWidgets('Looker app navigation test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const LookerApp());
    await tester.pumpAndSettle();

    // Test that the app can handle navigation
    // This is a basic smoke test to ensure no immediate crashes
    expect(find.byType(Scaffold), findsAtLeastNWidgets(1));
  });
}
