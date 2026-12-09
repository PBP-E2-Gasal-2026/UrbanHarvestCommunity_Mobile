import "dart:convert";

import "package:flutter_test/flutter_test.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:material_ui/material_ui.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:urbanharvestcommunity/screens/community/post_detail_page.dart";
import "package:urbanharvestcommunity/screens/profile.dart";
import "package:urbanharvestcommunity/utils/app_tabs.dart";

Map<String, dynamic> _post(int i) => {
  "id": "post-$i",
  "creator": "sari",
  "content": "Panen kangkung minggu ke-$i dari kebun hidroponik di atap rumah.",
  "created_at": "2026-12-0${i}T08:00:00Z",
  "updated_at": "2026-12-0${i}T08:00:00Z",
  "is_edited": false,
  "like_count": i * 2,
  "comment_count": i,
  "liked": false,
  "comments": [],
};

int profileFetches = 0;

final api = MockClient((request) async {
  final path = request.url.path;
  if (path == "/auth/api/profile/") profileFetches++;
  Object body;
  var status = 200;
  if (path == "/auth/api/profile/") {
    body = {"username": "sari", "bio": "Kebun hidroponik di atap.", "location": "Depok", "is_seller": false};
  } else if (path == "/forum/api/posts/") {
    body = {"results": [for (var i = 1; i <= 5; i++) _post(i)]};
  } else if (path.startsWith("/forum/api/posts/post-")) {
    body = _post(int.parse(path.split("-").last.replaceAll("/", "")));
  } else {
    status = 403;
    body = {"detail": "Tidak diizinkan."};
  }
  return http.Response(jsonEncode(body), status, headers: {"content-type": "application/json"});
});

Future<void> _pumpProfile(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({"token": "abc"});
  tester.view.physicalSize = const Size(390, 844) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await http.runWithClient(() async {
    await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
    await tester.pumpAndSettle();
  }, () => api);
}

void main() {
  testWidgets("posts are shown as a two-column card grid", (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpProfile(tester);

    final cards = find.byWidgetPredicate((w) => w.runtimeType.toString() == "_ProfilePostCard");
    expect(cards, findsNWidgets(5));

    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));
    final third = tester.getRect(cards.at(2));
    expect(second.top, first.top, reason: "kartu kedua di samping kartu pertama");
    expect(second.left, greaterThan(first.right));
    expect(third.top, greaterThan(first.bottom), reason: "kartu ketiga turun ke baris berikutnya");

    // Satu kartu dibacakan utuh oleh pembaca layar, termasuk jumlah suka dan komentar.
    final label = tester.getSemantics(find.textContaining("minggu ke-2 ")).label;
    expect(label, contains("4 suka"));
    expect(label, contains("2 komentar"));
    semantics.dispose();
  });

  testWidgets("tapping a post card opens the post detail", (tester) async {
    await _pumpProfile(tester);

    await http.runWithClient(() async {
      await tester.tap(find.textContaining("minggu ke-1 "));
      await tester.pumpAndSettle();
    }, () => api);

    expect(find.byType(PostDetailPage), findsOneWidget);
  });

  testWidgets("tapping the active Profil tab reloads without a full-page spinner", (tester) async {
    await _pumpProfile(tester);
    AppTabs.current.value = AppTab.profile;
    final before = profileFetches;

    await http.runWithClient(() async {
      AppTabs.select(AppTab.profile);
      await tester.pump();
      expect(find.text("sari"), findsOneWidget, reason: "profil lama tetap tampil");
      await tester.pumpAndSettle();
    }, () => api);

    expect(profileFetches, greaterThan(before));
    expect(find.text("sari"), findsOneWidget);
    AppTabs.current.value = AppTab.market;
  });
}
