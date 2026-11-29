// This is a basic Flutter widget test for Linkbook app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linkbook/main.dart';

void main() {
  testWidgets('Linkbook app starts', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const LinkbookApp());

    // Verify that the app starts with a loading indicator or home screen
    await tester.pump(const Duration(seconds: 1));
    
    // Basic smoke test - app should render without crashing
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
