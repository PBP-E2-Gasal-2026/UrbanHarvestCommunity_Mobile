import "package:material_ui/material_ui.dart";

import "../widgets/market_theme.dart";
import "ai_search/chat_interface.dart";
import "community.dart";
import "map.dart";
import "marketplace.dart";
import "profile_tab.dart";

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

/// Kerangka utama aplikasi: isi tab di atas, bottom navigation di bawah.
///
/// Tab baru dibangun saat pertama kali dibuka (supaya peta dan AI tidak
/// memuat data saat aplikasi baru dibuka), lalu tetap hidup di [IndexedStack]
/// sehingga posisi scroll, isi chat, dan posisi peta tidak hilang.
class MainShell extends StatefulWidget {
  final AppTab initialTab;

  const MainShell({super.key, this.initialTab = AppTab.market});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final Set<AppTab> _opened = {};

  @override
  void initState() {
    super.initState();
    AppTabs.current.value = widget.initialTab;
    _opened.add(widget.initialTab);
    AppTabs.current.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    AppTabs.current.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() => setState(() => _opened.add(AppTabs.current.value));

  Widget _page(AppTab tab) => switch (tab) {
    AppTab.market => const Marketplace(),
    AppTab.map => const MapPage(),
    AppTab.ai => const AiSearch(),
    AppTab.forum => const Community(),
    AppTab.profile => const ProfileTab(),
  };

  @override
  Widget build(BuildContext context) {
    final current = AppTabs.current.value;
    return PopScope(
      // Tombol kembali di tab lain mengarah ke Market dulu sebelum keluar aplikasi.
      canPop: current == AppTab.market,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) AppTabs.current.value = AppTab.market;
      },
      child: Theme(
        data: marketTheme,
        child: Scaffold(
          backgroundColor: MarketColors.canvas,
          body: IndexedStack(
            index: current.index,
            children: [
              for (final tab in AppTab.values)
                TickerMode(
                  enabled: tab == current,
                  child: _opened.contains(tab) ? _page(tab) : const SizedBox.shrink(),
                ),
            ],
          ),
          bottomNavigationBar: _BottomBar(
            current: current,
            onSelected: (tab) => AppTabs.current.value = tab,
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final AppTab current;
  final ValueChanged<AppTab> onSelected;

  const _BottomBar({required this.current, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: MarketColors.surface,
          surfaceTintColor: Colors.transparent,
          indicatorColor: MarketColors.brand.withValues(alpha: 0.22),
          height: 68,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
              color: states.contains(WidgetState.selected) ? Colors.white : MarketColors.muted,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              size: 24,
              color: states.contains(WidgetState.selected) ? MarketColors.brandSoft : MarketColors.muted,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: current.index,
          onDestinationSelected: (index) => onSelected(AppTab.values[index]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: "Market",
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: "Peta",
            ),
            NavigationDestination(
              icon: _AiIcon(selected: false),
              selectedIcon: _AiIcon(selected: true),
              label: "AI",
              tooltip: "AI Search",
            ),
            NavigationDestination(
              icon: Icon(Icons.forum_outlined),
              selectedIcon: Icon(Icons.forum),
              label: "Forum",
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: "Profil",
            ),
          ],
        ),
      ),
    );
  }
}

/// Ikon AI Search di tengah dibuat menonjol: pil hijau seukuran indikator
/// NavigationBar (64x32), bergradasi penuh saat tab ini aktif.
class _AiIcon extends StatelessWidget {
  final bool selected;

  const _AiIcon({required this.selected});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 64,
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: selected
            ? const LinearGradient(colors: [MarketColors.brand, MarketColors.brandHover])
            : null,
        color: selected ? null : MarketColors.brand.withValues(alpha: 0.16),
        border: Border.all(color: MarketColors.brandSoft.withValues(alpha: selected ? 0.6 : 0.3)),
        boxShadow: selected
            ? [BoxShadow(color: MarketColors.brand.withValues(alpha: 0.45), blurRadius: 14)]
            : null,
      ),
      child: Icon(
        Icons.auto_awesome,
        size: 20,
        color: selected ? Colors.white : MarketColors.brandSoft,
      ),
    );
  }
}
