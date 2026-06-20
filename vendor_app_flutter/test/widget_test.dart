import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app_flutter/main.dart';

void main() {
  testWidgets('VendorApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VendorApp());
    // App loads without crashing
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
