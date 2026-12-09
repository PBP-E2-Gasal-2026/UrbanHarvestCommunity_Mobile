import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:urbanharvestcommunity/main.dart";
import "package:urbanharvestcommunity/screens/landing.dart";
import "package:urbanharvestcommunity/screens/main_shell.dart";
import "package:urbanharvestcommunity/screens/splash.dart";

Future<void> _pastSplash(WidgetTester tester) async {
  await tester.pump(SplashScreen.minDuration);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("shows the logo and app name while starting", (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text("Urban Harvest"), findsOneWidget);
    expect(find.bySemanticsLabel("Logo Urban Harvest Community"), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await _pastSplash(tester);
  });

  testWidgets("first launch continues to the landing page", (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await _pastSplash(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(Landing), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
  });

  testWidgets("later launches skip straight to the bottom navigation", (tester) async {
    SharedPreferences.setMockInitialValues({Landing.introSeenKey: true});
    await tester.pumpWidget(const MyApp());
    await _pastSplash(tester);

    expect(find.byType(Landing), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  for (final size in const [Size(400, 800), Size(1280, 720)]) {
    testWidgets("keeps the logo centered on a ${size.width.toInt()}x${size.height.toInt()} screen", (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(milliseconds: 1200));

      final screen = Offset.zero & size;
      final logo = tester.getRect(find.bySemanticsLabel("Logo Urban Harvest Community"));
      final wordmark = tester.getRect(find.text("COMMUNITY"));
      expect(logo.center.dx, moreOrLessEquals(screen.center.dx, epsilon: 1));
      expect((logo.top + wordmark.bottom) / 2, moreOrLessEquals(screen.center.dy, epsilon: 1));
      for (final text in ["Urban Harvest", "Menumbuhkan pangan kota bersama"]) {
        expect(tester.getRect(find.text(text)).center.dx, moreOrLessEquals(screen.center.dx, epsilon: 1));
      }
      expect(
        tester.getRect(find.byType(LinearProgressIndicator)).center.dx,
        moreOrLessEquals(screen.center.dx, epsilon: 1),
      );

      tester.view.reset();
      await _pastSplash(tester);
    });
  }
}
