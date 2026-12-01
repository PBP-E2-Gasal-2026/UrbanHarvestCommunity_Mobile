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
  scaffoldBackgroundColor: MarketColors.canvas,
  colorScheme: const ColorScheme.dark(
    primary: MarketColors.brand,
    secondary: MarketColors.brandSoft,
    surface: MarketColors.surface,
    error: MarketColors.danger,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: MarketColors.canvas,
    foregroundColor: Colors.white,
    elevation: 0,
  ),
  cardTheme: CardThemeData(
    color: MarketColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: MarketColors.line),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.05),
    hintStyle: const TextStyle(color: MarketColors.muted),
    labelStyle: const TextStyle(color: MarketColors.muted),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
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
);

void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? Colors.red.shade700 : MarketColors.brand,
    ),
  );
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
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.15),
        ),
      ),
    );
    if (url.isEmpty) return fallback;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => fallback,
    );
  }
}
