import "package:material_ui/material_ui.dart";

/// Lima tujuan utama di bottom navigation, urut dari kiri ke kanan.
enum AppTab { market, map, ai, forum, profile }

/// Tab yang sedang aktif. Halaman mana pun (termasuk yang dibuka di atas shell)
/// bisa pindah tab lewat [AppTabs.go] tanpa menumpuk salinan halaman baru.
class AppTabs {
  static final ValueNotifier<AppTab> current = ValueNotifier(AppTab.market);

  /// Tutup semua halaman di atas shell lalu tampilkan [tab].
  static void go(BuildContext context, AppTab tab) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    current.value = tab;
  }
}
