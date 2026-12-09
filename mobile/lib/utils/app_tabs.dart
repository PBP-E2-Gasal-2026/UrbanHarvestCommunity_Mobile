import "dart:async";

import "package:material_ui/material_ui.dart";

/// Lima tujuan utama di bottom navigation, urut dari kiri ke kanan.
enum AppTab { market, map, ai, forum, profile }

enum TabEventKind {
  /// Pengguna pindah ke tab ini dari tab lain.
  entered,

  /// Pengguna mengetuk tab yang sedang aktif.
  reselected,
}

class TabEvent {
  final AppTab tab;
  final TabEventKind kind;

  TabEvent(this.tab, this.kind);
}

/// Tab yang sedang aktif. Halaman mana pun (termasuk yang dibuka di atas shell)
/// bisa pindah tab lewat [AppTabs.go] tanpa menumpuk salinan halaman baru.
class AppTabs {
  static final ValueNotifier<AppTab> current = ValueNotifier(AppTab.market);

  static final _events = StreamController<TabEvent>.broadcast();

  /// Kejadian pindah tab dan ketuk ulang, didengar oleh [TabRefresh].
  static Stream<TabEvent> get events => _events.stream;

  /// Dipanggil bottom navigation saat sebuah tab diketuk.
  static void select(AppTab tab) {
    if (current.value == tab) {
      _events.add(TabEvent(tab, TabEventKind.reselected));
      return;
    }
    current.value = tab;
    _events.add(TabEvent(tab, TabEventKind.entered));
  }

  /// Tutup semua halaman di atas shell lalu tampilkan [tab].
  static void go(BuildContext context, AppTab tab) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    if (current.value != tab) select(tab);
  }
}

/// Untuk State halaman sebuah tab. Tab tetap hidup di bottom navigation,
/// jadi datanya tidak dimuat ulang otomatis saat pindah tab. Mixin ini:
///
/// * mengetuk tab yang sedang aktif: scroll ke atas lalu refresh dengan
///   indikator tarik-untuk-refresh;
/// * kembali ke tab setelah lebih dari [staleAfter]: refresh diam-diam,
///   data lama tetap tampil sampai data baru datang.
mixin TabRefresh<T extends StatefulWidget> on State<T> {
  static const staleAfter = Duration(minutes: 1);

  /// Sumber waktu; diganti di test untuk mensimulasikan data yang basi.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// Tab tempat halaman ini tampil.
  AppTab get tab;

  /// RefreshIndicator halaman, dipakai saat tab diketuk ulang.
  GlobalKey<RefreshIndicatorState> get refreshIndicatorKey;

  /// Scroll utama halaman, digulung ke atas saat tab diketuk ulang.
  ScrollController? get tabScrollController;

  /// Muat ulang data tanpa mengganti konten dengan spinner.
  Future<void> refreshSilently();

  StreamSubscription<TabEvent>? _tabEvents;
  DateTime _lastRefresh = clock();

  @override
  void initState() {
    super.initState();
    _tabEvents = AppTabs.events.listen(_onTabEvent);
  }

  @override
  void dispose() {
    _tabEvents?.cancel();
    super.dispose();
  }

  void _onTabEvent(TabEvent event) {
    if (event.tab != tab || !mounted) return;
    switch (event.kind) {
      case TabEventKind.reselected:
        _lastRefresh = clock();
        final scroll = tabScrollController;
        if (scroll != null && scroll.hasClients && scroll.offset > 0) {
          scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
        }
        final indicator = refreshIndicatorKey.currentState;
        // Tanpa RefreshIndicator (misalnya sedang menampilkan pesan error), muat ulang langsung.
        indicator != null ? indicator.show() : refreshSilently();
      case TabEventKind.entered:
        if (clock().difference(_lastRefresh) < staleAfter) return;
        _lastRefresh = clock();
        refreshSilently();
    }
  }
}
