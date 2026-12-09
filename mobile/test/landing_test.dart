import "dart:convert";

import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:urbanharvestcommunity/screens/landing.dart";
import "package:urbanharvestcommunity/screens/landing/dotted_globe.dart";
import "package:urbanharvestcommunity/screens/landing/land_mask.g.dart";

bool _isLand(List<int> mask, double lat, double lon) {
  final row = ((90 - lat) / landMaskStep).floor();
  final col = ((lon + 180) / landMaskStep).floor();
  final index = row * landMaskCols + col;
  return (mask[index >> 3] >> (index & 7)) & 1 == 1;
}

/// Scroll view utama halaman (TextField juga punya Scrollable sendiri).
final _page = find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).first;

Future<void> _pumpLanding(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const MaterialApp(home: Landing()));
  await tester.pump();
}

void main() {
  testWidgets("shows every landing section from the web page", (tester) async {
    await _pumpLanding(tester);

    for (final text in [
      "Growing The\nFuture of Agriculture",
      "Jelajahi Solusi Panen",
      "Solusi Lengkap Urban Farming",
      "Marketplace & Hasil Panen Segar",
      "Forum & Berbagi Pengetahuan",
      "Pencarian Komoditas Cerdas",
      "Katalog Tervalidasi",
      "Peta Kebun & Titik Pengambilan",
      "Cultivating A Sustainable\nFuture Together",
      "Berlangganan",
      "Urban Harvest",
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets("hero CTA opens the bottom navigation and remembers the intro", (tester) async {
    await _pumpLanding(tester);

    await tester.tap(find.text("Jelajahi Solusi Panen"));
    await tester.pumpAndSettle();

    expect(find.text("Cari sayur, buah, bibit..."), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(Landing), findsNothing, reason: "landing diganti, tidak ditumpuk");
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(Landing.introSeenKey), isTrue);
  });

  testWidgets("globe animates only while it is on screen", (tester) async {
    await _pumpLanding(tester);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse, reason: "globe di luar layar tidak boleh berputar");

    await tester.scrollUntilVisible(find.byType(DottedGlobe), 400, scrollable: _page);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isTrue, reason: "globe yang terlihat harus berputar");

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 5000));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets("globe stays still when system animations are disabled", (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pumpLanding(tester);

    await tester.scrollUntilVisible(find.byType(DottedGlobe), 400, scrollable: _page);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets("subscribe field accepts input and closes the keyboard on submit", (tester) async {
    await _pumpLanding(tester);
    final field = find.widgetWithText(TextField, "Alamat Email Anda");

    await tester.scrollUntilVisible(field, 400, scrollable: _page);
    // Tunggu animasi scroll selesai; selama scroll, konten mengabaikan tap.
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(field, "warga@example.com");
    await tester.tap(find.text("Berlangganan"));
    await tester.pump();

    expect(find.text("warga@example.com"), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  test("land mask covers the 2 degree world grid", () {
    final mask = base64.decode(landMaskBase64);
    expect(mask.length, (landMaskCols * landMaskRows / 8).ceil());
    expect(_isLand(mask, -6.2, 106.8), isTrue, reason: "Jakarta");
    expect(_isLand(mask, 48.8, 2.3), isTrue, reason: "Paris");
    expect(_isLand(mask, 0, -150), isFalse, reason: "Samudra Pasifik");
    expect(_isLand(mask, -30, 0), isFalse, reason: "Samudra Atlantik");
  });
}
