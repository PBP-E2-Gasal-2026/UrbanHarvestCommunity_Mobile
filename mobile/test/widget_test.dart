import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:urbanharvestcommunity/main.dart';
import 'package:urbanharvestcommunity/utils/format.dart';

void main() {
  testWidgets('drawer bisa pindah ke marketplace', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    expect(find.text('Growing The\nFuture of Agriculture'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marketplace'));
    await tester.pumpAndSettle();

    expect(find.text('Cari sayur, buah, bibit...'), findsOneWidget);
  });

  test('format rupiah', () {
    expect(rupiah(7000), 'Rp7.000');
    expect(rupiah(1250000), 'Rp1.250.000');
    expect(rupiah(500), 'Rp500');
  });
}
