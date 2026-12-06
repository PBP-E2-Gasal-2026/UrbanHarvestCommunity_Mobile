import "dart:ui";

import "package:material_ui/material_ui.dart";

class MarketColors {
  static const canvas = Color(0xFF080C09);
  static const surface = Color(0xFF0A0A0A);
  static const surface2 = Color(0xFF171717);
  static const placeholder = Color(0xFF14261C);
  static const line = Color(0xFF262626);
  static const brand = Color(0xFF059669);
  static const brandHover = Color(0xFF10B981);
  static const brandSoft = Color(0xFF6EE7B7);
  static const body = Color(0xFFD4D4D4);
  static const muted = Color(0xFFA3A3A3);
  static const danger = Color(0xFFF87171);
}

final ThemeData marketTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: Colors.transparent,
  colorScheme: const ColorScheme.dark(
    primary: MarketColors.brand,
    secondary: MarketColors.brandSoft,
    surface: MarketColors.surface,
    error: MarketColors.danger,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0x99080C09),
    foregroundColor: Colors.white,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white, letterSpacing: -0.3),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Color(0xF2171717),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: const Color(0xF2171717),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
    ),
  ),
  popupMenuTheme: PopupMenuThemeData(
    color: const Color(0xF2171717),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(shape: StadiumBorder(), elevation: 0),
  cardTheme: CardThemeData(
    color: Colors.white.withValues(alpha: 0.06),
    elevation: 0,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.05),
    hintStyle: const TextStyle(color: MarketColors.muted),
    labelStyle: const TextStyle(color: MarketColors.muted),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: MarketColors.brand,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      textStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.white.withValues(alpha: 0.05),
    selectedColor: Colors.white,
    labelStyle: const TextStyle(color: Colors.white),
    secondaryLabelStyle: const TextStyle(color: MarketColors.surface),
    side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
  ),
  dividerColor: MarketColors.line,
  dividerTheme: DividerThemeData(color: Colors.white.withValues(alpha: 0.08), thickness: 1),
  tabBarTheme: TabBarThemeData(
    labelColor: Colors.white,
    unselectedLabelColor: MarketColors.muted,
    dividerColor: Colors.transparent,
    indicatorSize: TabBarIndicatorSize.tab,
    labelStyle: const TextStyle(fontWeight: FontWeight.w600),
    indicator: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
    ),
  ),
);

void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message), backgroundColor: error ? Colors.red.shade700 : MarketColors.brand));
}

class ProductImage extends StatelessWidget {
  final String url;
  final String name;
  final double fontSize;

  const ProductImage({super.key, required this.url, required this.name, this.fontSize = 64});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: MarketColors.placeholder,
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? "?" : name[0].toUpperCase(),
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.15)),
      ),
    );
    if (url.isEmpty) return fallback;
    return Image.network(url, fit: BoxFit.cover, errorBuilder: (context, error, stack) => fallback);
  }
}

class MarketPage extends StatelessWidget {
  final Widget child;

  const MarketPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: MarketColors.canvas)),
          Positioned(top: -120, left: -80, child: _glow(MarketColors.brand.withValues(alpha: 0.22), 320)),
          Positioned(bottom: -140, right: -100, child: _glow(MarketColors.brandSoft.withValues(alpha: 0.10), 360)),
          Positioned.fill(child: child),
        ],
      ),
    );
  }

  Widget _glow(Color color, double size) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}

class GlassBlur extends StatelessWidget {
  const GlassBlur({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
          ),
        ),
      ),
    );
  }
}

class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  const Glass({super.key, required this.child, this.radius = 24, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class GlassBar extends StatelessWidget {
  final Widget child;

  const GlassBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: MarketColors.canvas.withValues(alpha: 0.6),
            border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
          ),
          child: SafeArea(
            top: false,
            child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: child),
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final Widget? action;

  const EmptyState({super.key, required this.icon, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Glass(
              radius: 999,
              padding: const EdgeInsets.all(22),
              child: Icon(icon, size: 36, color: MarketColors.brandSoft),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MarketColors.muted),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
