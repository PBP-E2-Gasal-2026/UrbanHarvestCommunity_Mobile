import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:urbanharvestcommunity/main.dart';

void main() {
  testWidgets('drawer bisa pindah ke marketplace', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Landing Page'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marketplace'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to the Marketplace!'), findsOneWidget);
  });
}
