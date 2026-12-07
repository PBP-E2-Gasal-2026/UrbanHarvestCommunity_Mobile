import "dart:math" as math;

import "package:material_ui/material_ui.dart";

import "landing_style.dart";

/// CSS `brightness(b) contrast(c)` sebagai matriks warna.
ColorFilter cssBrightnessContrast(double brightness, double contrast) {
  final scale = brightness * contrast;
  final offset = 0.5 * (1 - contrast) * 255;
  return ColorFilter.matrix([
    scale, 0, 0, 0, offset, //
    0, scale, 0, 0, offset, //
    0, 0, scale, 0, offset, //
    0, 0, 0, 1, 0, //
  ]);
}

/// Hero landing: foto aerial, judul, deskripsi, dan CTA ke marketplace.
class HeroSection extends StatelessWidget {
  final VoidCallback onExplore;

  const HeroSection({super.key, required this.onExplore});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // min-h-[95vh]
    final height = math.max(size.height * 0.95, 600.0).floorToDouble();
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColorFiltered(
            colorFilter: cssBrightnessContrast(0.9, 1.05),
            child: Image.asset(
              "assets/images/hero-aerial-bg.jpg",
              fit: BoxFit.cover,
              semanticLabel: "Urban Agriculture Aerial Field",
            ),
          ),
          // bg-gradient-to-b from-black/40 via-transparent to-canvas
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66000000), Color(0x00000000), LandingColors.canvas],
              ),
            ),
          ),
          // h-40 bg-gradient-to-t from-canvas to-transparent
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 160,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [LandingColors.canvas, LandingColors.canvas, Color(0x00080C09)],
                  stops: [0, 0.05, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              // pt-28 pb-12 px-4 (pt dikurangi tinggi toolbar karena SafeArea)
              padding: const EdgeInsets.fromLTRB(16, 80, 16, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Growing The\nFuture of Agriculture",
                    style: LandingText.displayStyle(36).copyWith(
                      shadows: const [Shadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 4))],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Memberdayakan petani perkotaan dengan solusi pertanian berkelanjutan, kecerdasan buatan, "
                        "dan marketplace berbasis data untuk meningkatkan produktivitas dan menjaga ketahanan pangan.",
                        style: LandingText.sansStyle(14, color: Colors.white.withValues(alpha: 0.8), height: 1.625),
                      ),
                      const SizedBox(height: 24),
                      DecoratedBox(
                        // shadow-xl
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(999)),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x1A000000),
                              blurRadius: 25,
                              offset: Offset(0, 20),
                              spreadRadius: -5,
                            ),
                          ],
                        ),
                        child: PillButton(
                          label: "Jelajahi Solusi Panen",
                          trailingIcon: landingArrowIcon,
                          onPressed: onExplore,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
