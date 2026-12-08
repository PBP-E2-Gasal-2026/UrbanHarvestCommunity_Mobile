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
}
