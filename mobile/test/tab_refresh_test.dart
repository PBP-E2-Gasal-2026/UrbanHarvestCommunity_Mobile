import "dart:convert";

import "package:flutter_test/flutter_test.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:material_ui/material_ui.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:urbanharvestcommunity/screens/main_shell.dart";

/// Label tab di bottom navigation.
Finder _tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

int _forumFetches = 0;

Map<String, dynamic> _post(String id, String content) => {
  "id": id,
  "creator": "sari",
  "content": content,
  "created_at": "2026-12-01T08:00:00Z",
  "updated_at": "2026-12-01T08:00:00Z",
  "like_count": 0,
  "comment_count": 0,
};

final _api = MockClient((request) async {
  // Respons sengaja lambat supaya keadaan "sedang memuat ulang" bisa diperiksa.
  await Future<void>.delayed(const Duration(milliseconds: 300));
  final path = request.url.path;
  if (path == "/forum/api/posts/") {
    _forumFetches++;
    return http.Response(
      jsonEncode({
        "results": [
          _post("p0", "Postingan versi $_forumFetches"),
          for (var i = 1; i <= 8; i++) _post("p$i", "Cerita kebun ke-$i"),
        ],
      }),
      200,
    );
  }
  return http.Response(jsonEncode({"detail": "tidak ada"}), 404);
});

Future<void> _run(WidgetTester tester, Future<void> Function() body) => http.runWithClient(body, () => _api);

Future<void> _pumpForum(WidgetTester tester) async {
  await _run(tester, () async {
    await tester.pumpWidget(const MaterialApp(home: MainShell(initialTab: AppTab.forum)));
    await tester.pumpAndSettle();
  });
}

void main() {
  late DateTime now;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _forumFetches = 0;
    now = DateTime(2026, 12, 9, 10);
    TabRefresh.clock = () => now;
  });
  tearDown(() => TabRefresh.clock = DateTime.now);

  testWidgets("switching back to a tab keeps its data without refetching", (tester) async {
    await _pumpForum(tester);
    expect(_forumFetches, 1);

    await _run(tester, () async {
      await tester.tap(_tab("Market"));
      await tester.pumpAndSettle();
      now = now.add(const Duration(seconds: 30));
      await tester.tap(_tab("Forum"));
      await tester.pumpAndSettle();
    });

    expect(_forumFetches, 1, reason: "data belum basi");
    expect(find.text("Postingan versi 1"), findsOneWidget);
  });

  testWidgets("returning after the data is stale refreshes silently", (tester) async {
    await _pumpForum(tester);

    await _run(tester, () async {
      await tester.tap(_tab("Market"));
      await tester.pumpAndSettle();
      now = now.add(const Duration(minutes: 2));
      await tester.tap(_tab("Forum"));
      await tester.pump(const Duration(milliseconds: 100));

      // Selama memuat ulang, postingan lama tetap tampil tanpa spinner.
      expect(find.text("Postingan versi 1"), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pumpAndSettle();
    });

    expect(_forumFetches, 2);
    expect(find.text("Postingan versi 2"), findsOneWidget);
  });

  testWidgets("tapping the active tab scrolls to the top and refreshes", (tester) async {
    await _pumpForum(tester);
    final scrollable = find.descendant(of: find.byType(RefreshIndicator), matching: find.byType(Scrollable)).first;
    final position = tester.state<ScrollableState>(scrollable).position;
    await tester.drag(scrollable, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));

    await _run(tester, () async {
      await tester.tap(_tab("Forum"));
      await tester.pumpAndSettle();
    });

    expect(position.pixels, 0);
    expect(_forumFetches, 2);
    expect(find.text("Postingan versi 2"), findsOneWidget);
  });
}
