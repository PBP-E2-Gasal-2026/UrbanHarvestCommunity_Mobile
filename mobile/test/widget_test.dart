import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:urbanharvestcommunity/screens/main_shell.dart';
import 'package:urbanharvestcommunity/utils/format.dart';

/// Label tab di bottom navigation (Marketplace juga punya tombol "Peta").
Finder _tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _pumpShell(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: MainShell()));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('bottom navigation punya lima tab dan dibuka di Market', (tester) async {
    await _pumpShell(tester);

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    for (final label in ['Market', 'Peta', 'AI', 'Forum', 'Profil']) {
      expect(_tab(label), findsOneWidget, reason: label);
    }
    expect(find.text('Cari sayur, buah, bibit...'), findsOneWidget);
  });

  testWidgets('pindah tab menampilkan halaman tujuan', (tester) async {
    await _pumpShell(tester);

    await tester.tap(_tab('Forum'));
    await tester.pumpAndSettle();
    expect(find.text('Forum Komunitas'), findsOneWidget);

    await tester.tap(_tab('AI'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk terlebih dahulu untuk bertanya ke AI Search.'), findsOneWidget);
  });

  testWidgets('tab Profil menampilkan form masuk untuk tamu', (tester) async {
    await _pumpShell(tester);

    await tester.tap(_tab('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Urban Harvest'), findsOneWidget);
    expect(find.text('Belum punya akun?'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Daftar'), findsOneWidget);
  });

  testWidgets('form masuk berada di tengah dengan lebar terbatas', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpShell(tester);
    await tester.tap(_tab('Profil'));
    await tester.pumpAndSettle();

    final card = tester.getRect(find.byType(Card));
    expect(card.width, lessThanOrEqualTo(400));
    expect(card.center.dx, closeTo(600, 1));
    expect(find.byType(AppBar), findsNothing, reason: 'tab Profil tidak punya tujuan kembali');
  });

  testWidgets('daftar dibuka dari form masuk dan bisa kembali', (tester) async {
    await _pumpShell(tester);
    await tester.tap(_tab('Profil'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.widgetWithText(TextButton, 'Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Buat akun baru'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(TextButton, 'Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Urban Harvest'), findsOneWidget);
  });

  testWidgets('tab Profil menampilkan profil saat sudah masuk', (tester) async {
    SharedPreferences.setMockInitialValues({'token': 'abc'});
    await _pumpShell(tester);

    await tester.tap(_tab('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(find.text('Masuk ke Urban Harvest'), findsNothing);
  });

  testWidgets('tombol Keluar di AppBar profil meminta konfirmasi', (tester) async {
    SharedPreferences.setMockInitialValues({'token': 'abc'});
    await _pumpShell(tester);
    await tester.tap(_tab('Profil'));
    await tester.pumpAndSettle();

    final logout = find.descendant(of: find.byType(AppBar), matching: find.text('Keluar'));
    expect(logout, findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byIcon(Icons.logout_rounded)), findsOneWidget);

    await tester.tap(logout);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Saya'), findsOneWidget, reason: 'batal tidak mengeluarkan akun');

    await tester.tap(logout);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Keluar')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke Urban Harvest'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('token'), isNull);
  });

  testWidgets('tombol kembali di tab lain kembali ke Market', (tester) async {
    await _pumpShell(tester);
    await tester.tap(_tab('Forum'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Cari sayur, buah, bibit...'), findsOneWidget);
    expect(find.text('Forum Komunitas'), findsNothing);
  });

  testWidgets('AppTabs.go menutup halaman di atas shell lalu pindah tab', (tester) async {
    await _pumpShell(tester);
    final shellContext = tester.element(find.byType(NavigationBar));
    Navigator.of(shellContext).push(
      MaterialPageRoute(builder: (context) => const Scaffold(body: Text('Halaman detail'))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Halaman detail'), findsOneWidget);

    AppTabs.go(tester.element(find.text('Halaman detail')), AppTab.forum);
    await tester.pumpAndSettle();
    expect(find.text('Halaman detail'), findsNothing);
    expect(find.text('Forum Komunitas'), findsOneWidget);
  });

  test('format rupiah', () {
    expect(rupiah(7000), 'Rp7.000');
    expect(rupiah(1250000), 'Rp1.250.000');
    expect(rupiah(500), 'Rp500');
  });
}
