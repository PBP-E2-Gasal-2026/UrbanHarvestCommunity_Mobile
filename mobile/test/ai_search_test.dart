import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:urbanharvestcommunity/models/ai_search.dart";
import "package:urbanharvestcommunity/screens/ai_search/chat_interface.dart";
import "package:urbanharvestcommunity/screens/ai_search/chat_intro.dart";
import "package:urbanharvestcommunity/screens/ai_search/chat_turn.dart";
import "package:urbanharvestcommunity/screens/ai_search/prompt_limits.dart";
import "package:urbanharvestcommunity/screens/ai_search/thinking_panel.dart";
import "package:urbanharvestcommunity/widgets/market_theme.dart";

Map<String, dynamic> _productJson(int id, {int stock = 5, String name = "Tomat Cherry Organik"}) => {
  "id": id,
  "name": name,
  "description": "",
  "image_url": "",
  "price": 25000,
  "unit": "kg",
  "stock": stock,
  "category": {"id": 1, "name": "Sayuran", "slug": "sayuran"},
  "location": "Depok",
  "url": "/marketplace/products/$id/",
  "is_available": stock > 0,
};

Widget _host(Widget child) => MaterialApp(
  home: MarketPage(
    child: Scaffold(
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

void main() {
  test("parses a succeeded job status payload", () {
    final result = AiSearchResult.fromJson({
      "id": "4b6f1c1e-0000-0000-0000-000000000000",
      "status": "succeeded",
      "error_code": "",
      "explanation": "Ini tomat yang cocok.",
      "degraded": false,
      "filters": {
        "keyword": "tomat",
        "categories": ["sayuran"],
        "min_price": null,
        "max_price": 30000,
        "location": "Depok",
        "in_stock": true,
        "sort": "price_asc",
        "limit": 20,
      },
      "products": [_productJson(7)],
    });

    expect(result.isDone, isTrue);
    expect(result.isFailed, isFalse);
    expect(result.products.single.categoryName, "Sayuran");
    expect(interpretFilters(result.filters), [
      "Kata kunci: tomat",
      "Kategori: sayuran",
      "Lokasi: Depok",
      "Harga maksimum: Rp30.000",
      "Hanya produk yang tersedia",
      "Urutkan dari harga termurah",
    ]);
  });

  test("falls back to a generic interpretation line", () {
    expect(interpretFilters(AiSearchFilters()), ["Membaca permintaan dan mencocokkannya dengan katalog"]);
    expect(interpretFilters(AiSearchFilters(), degraded: true), [
      "Rekomendasi AI belum tersedia, memakai hasil filter",
    ]);
  });

  test("enforces the 500 word and 5000 character prompt limits", () {
    expect(PromptLimits.of("tomat  murah\ndi Depok").words, 4);
    expect(PromptLimits.of("tomat").label, "1/500 kata");
    expect(PromptLimits.of(List.filled(500, "a").join(" ")).overLimit, isFalse);

    final tooManyWords = PromptLimits.of(List.filled(501, "a").join(" "));
    expect(tooManyWords.overLimit, isTrue);
    expect(tooManyWords.error, "Maksimal 500 kata. Kurangi kata sebelum mencari.");

    final tooLong = PromptLimits.of("🍅" * 5001);
    expect(tooLong.characters, 5001);
    expect(tooLong.error, startsWith("Maksimal 5.000 karakter"));
  });

  testWidgets("renders a finished turn with products without overflow", (tester) async {
    final turn = ChatTurn("tomat di Depok di bawah Rp30.000")
      ..result = AiSearchResult.fromJson({
        "id": "x",
        "status": "succeeded",
        "explanation": "Ini pilihan tomat yang cocok.",
        "filters": {"keyword": "tomat"},
        "products": [
          _productJson(1, name: "Tomat Cherry Organik Segar Langsung dari Kebun Atap Depok"),
          _productJson(2, stock: 0),
        ],
      });

    await tester.pumpWidget(_host(ChatTurnView(turn: turn)));
    // Produk baru muncul setelah jawaban selesai "diketik".
    expect(find.text("Rp25.000/kg"), findsNothing);
    await tester.pumpAndSettle();

    expect(turn.revealed, isTrue);
    expect(find.text("Selesai berpikir"), findsOneWidget);
    expect(find.text("Ini pilihan tomat yang cocok."), findsOneWidget);
    expect(find.text("Rp25.000/kg"), findsNWidgets(2));
    expect(find.textContaining("Habis"), findsOneWidget);

    await tester.tap(find.text("Selesai berpikir"));
    await tester.pumpAndSettle();
    expect(find.text("Kata kunci: tomat"), findsOneWidget);
  });

  testWidgets("shows failure state without interpretation", (tester) async {
    final turn = ChatTurn("apa saja")..error = "Koneksi terputus. Silakan coba lagi.";

    await tester.pumpWidget(_host(ChatTurnView(turn: turn)));
    await tester.pumpAndSettle();

    expect(find.text("Tidak dapat memproses"), findsOneWidget);
    expect(find.text("Koneksi terputus. Silakan coba lagi."), findsOneWidget);
  });

  testWidgets("intro sends the tapped example prompt", (tester) async {
    String? asked;
    await tester.pumpWidget(
      MaterialApp(
        home: MarketPage(
          child: Scaffold(
            body: ChatIntro(onExample: (text) => asked = text, onOpenMarketplace: () {}),
          ),
        ),
      ),
    );

    expect(find.text("Tanya. Temukan. Panen."), findsOneWidget);
    await tester.tap(find.text("Kompos di sekitar Bogor"));
    expect(asked, "Kompos di sekitar Bogor");
  });

  testWidgets("asks guests to log in before chatting", (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: AiSearch()));
    await tester.pumpAndSettle();

    expect(find.text("Masuk terlebih dahulu untuk bertanya ke AI Search."), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets("shows the intro and composer when logged in", (tester) async {
    SharedPreferences.setMockInitialValues({"token": "abc"});
    await tester.pumpWidget(const MaterialApp(home: AiSearch()));
    await tester.pumpAndSettle();

    expect(find.text("Tanya. Temukan. Panen."), findsOneWidget);
    expect(find.text("0/500 kata"), findsOneWidget);
    await tester.enterText(find.byType(TextField), "tomat murah di Depok");
    await tester.pump();
    expect(find.text("4/500 kata"), findsOneWidget);
  });
}
