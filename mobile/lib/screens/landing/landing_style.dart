import "package:material_ui/material_ui.dart";

import "../../widgets/market_theme.dart";

/// Token design system web (`api/static/css/input.css`) yang dipakai landing.
class LandingColors {
  static const canvas = MarketColors.canvas;
  static const surface = MarketColors.surface;
  static const surface2 = MarketColors.surface2;
  static const line = MarketColors.line;
  static const brand = MarketColors.brand;
  static const brandSoft = MarketColors.brandSoft;
  static const body = MarketColors.body;
  static const muted = MarketColors.muted;
  static const ink = Color(0xFF0A0A0A);
  static const whiteHover = Color(0xFFF1F5F9);
  static const glass = Color(0x14FFFFFF); // white / 0.08
  static const glassBorder = Color(0x40FFFFFF); // white / 0.25
  static const focus = Color(0xFF34D399);
}

/// `--font-display` (Playfair Display) dan `--font-sans` (Plus Jakarta Sans).
class LandingText {
  static const display = "PlayfairDisplay";
  static const sans = "PlusJakartaSans";

  static TextStyle displayStyle(double size, {FontWeight weight = FontWeight.w400, Color color = Colors.white}) =>
      TextStyle(
        fontFamily: display,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.08,
        letterSpacing: -0.025 * size, // tracking-tight
      );

  static TextStyle sansStyle(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = Colors.white,
    double? height,
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: sans,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// Ikon panah "↗" yang dipakai tombol CTA web.
const landingArrowIcon = Icons.north_east_rounded;

/// Padanan `.btn .btn-primary` (dan `.btn-sm`) di web.
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool small;
  final IconData? trailingIcon;

  const PillButton({super.key, required this.label, required this.onPressed, this.small = false, this.trailingIcon});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: LandingColors.ink,
        overlayColor: LandingColors.whiteHover,
        padding: small
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        // Web/desktop memakai density compact secara default; kunci agar ukuran sama dengan CSS di semua platform.
        visualDensity: VisualDensity.standard,
        shape: const StadiumBorder(),
        textStyle: LandingText.sansStyle(small ? 12 : 14, weight: FontWeight.w600, height: 1.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (trailingIcon != null) ...[const SizedBox(width: 8), Icon(trailingIcon, size: small ? 14 : 16)],
        ],
      ),
    );
  }
}
