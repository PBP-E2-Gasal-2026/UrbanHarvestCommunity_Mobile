import "dart:math" as math;
import "dart:ui";

import "package:material_ui/material_ui.dart";

import "dotted_globe.dart";
import "landing_style.dart";

/// Section "Solusi Lengkap Urban Farming" dari `landing.html`.
///
/// Di layar sempit grid web menjadi satu kolom: kartu ditumpuk dan dipisah
/// garis `border-line` di dalam satu kontainer kaca.
class SolutionsSection extends StatelessWidget {
  const SolutionsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[const _MarketplaceCard(), const _ForumCard(), const _SearchCard(), const _MapCard()];
    return Padding(
      // py-20 px-4
      padding: const EdgeInsets.fromLTRB(16, 80, 16, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Text(
                  "Solusi Lengkap Urban Farming",
                  textAlign: TextAlign.center,
                  style: LandingText.displayStyle(30).copyWith(height: 1.2),
                ),
                const SizedBox(height: 20),
                Text(
                  "Menghubungkan petani urban, warga perkotaan, komunitas kebun, dan pembeli melalui platform "
                  "kolaboratif berbasis kecerdasan buatan.",
                  textAlign: TextAlign.center,
                  style: LandingText.sansStyle(14, color: LandingColors.muted, height: 1.43),
                ),
              ],
            ),
          ),
          const SizedBox(height: 44), // my-5 paragraf + mt-16 grid
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: LandingColors.surface.withValues(alpha: 0.7),
                  border: Border.all(color: LandingColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < cards.length; i++)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: i == cards.length - 1
                              ? null
                              : const Border(bottom: BorderSide(color: LandingColors.line)),
                        ),
                        child: cards[i],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka satu kartu solusi: judul, deskripsi, lalu visual.
class SolutionCard extends StatelessWidget {
  final String title;
  final String description;
  final Widget visual;

  const SolutionCard({super.key, required this.title, required this.description, required this.visual});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32), // p-8
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: LandingText.sansStyle(24, weight: FontWeight.w600, height: 1.33, letterSpacing: -0.6)),
          const SizedBox(height: 12),
          Text(description, style: LandingText.sansStyle(14, color: LandingColors.muted, height: 1.43)),
          const SizedBox(height: 12),
          visual,
        ],
      ),
    );
  }
}

/// Gradasi pemudar tepi (`bg-gradient-to-*` dari warna surface).
class EdgeFade extends StatelessWidget {
  final Alignment from;
  final List<Color> colors;

  const EdgeFade({super.key, required this.from, required this.colors});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: from, end: Alignment(-from.x, -from.y), colors: colors),
        ),
      ),
    );
  }
}

const _surfaceClear = Color(0x000A0A0A);
final _surface80 = LandingColors.surface.withValues(alpha: 0.8);

class _MarketplaceCard extends StatelessWidget {
  const _MarketplaceCard();

  @override
  Widget build(BuildContext context) {
    return SolutionCard(
      title: "Marketplace & Hasil Panen Segar",
      description:
          "Eksplorasi sayuran hidroponik, buah organik, bibit, pupuk kompos, hingga perlengkapan tani langsung "
          "dari kebun urban sekitar Anda.",
      visual: SizedBox(
        height: 320, // h-80
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 32), // px-2 py-8
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LandingColors.surface2,
                  border: Border.all(color: LandingColors.line.withValues(alpha: 0.8)),
                  boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 50, offset: Offset(0, 25))],
                ),
                child: Image.asset(
                  "assets/images/harvest-portrait.png",
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  semanticLabel: "Panen Hidroponik Komunitas",
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 144,
              child: EdgeFade(from: Alignment.bottomCenter, colors: [LandingColors.surface, _surface80, _surfaceClear]),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 144,
              child: EdgeFade(from: Alignment.topCenter, colors: [_surface80, _surfaceClear]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Foto kolase forum yang sama dengan web (Unsplash).
const _forumPhotos = <(String, String, double)>[
  ("photo-1592417817098-8f3d6eb22509", "Sayuran Segar", -6),
  ("photo-1530836369250-ef72a3f5cda8", "Bibit Tanaman", 3),
  ("photo-1585320806297-9794b3e4eeae", "Kebun Rooftop", -3),
  ("photo-1540420773420-3366772f4999", "Hasil Panen", 6),
  ("photo-1523348837708-15d4a09cfac2", "Perawatan Tanaman", -6),
];

class _ForumCard extends StatelessWidget {
  const _ForumCard();

  @override
  Widget build(BuildContext context) {
    return SolutionCard(
      title: "Forum & Berbagi Pengetahuan",
      description:
          "Ruang diskusi tanya jawab hama tanaman, tips nutrisi hidroponik, dan dokumentasi panen sesama "
          "pegiat tani kota.",
      // overflow-hidden: foto boleh lebih lebar dari kartu tapi dipotong di tepinya.
      visual: ClipRect(
        child: SizedBox(
          height: 320,
          child: Stack(
            fit: StackFit.expand,
            children: [
              OverflowBox(
                maxWidth: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Baris atas digeser ke kiri (-ml-16), baris bawah di tengah.
                    Transform.translate(offset: const Offset(-32, 0), child: _PhotoRow(_forumPhotos.sublist(0, 3))),
                    const SizedBox(height: 16),
                    _PhotoRow(_forumPhotos.sublist(3)),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 64,
                child: EdgeFade(from: Alignment.centerLeft, colors: [LandingColors.surface, _surfaceClear]),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 64,
                child: EdgeFade(from: Alignment.centerRight, colors: [LandingColors.surface, _surfaceClear]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Deretan foto miring yang saling menumpuk (`-mr-6`).
class _PhotoRow extends StatelessWidget {
  final List<(String, String, double)> photos;

  const _PhotoRow(this.photos);

  static const double _photo = 112; // h-28 w-28
  static const double _tile = _photo + 12 + 2; // p-1.5 + border
  static const double _overlap = 24;

  @override
  Widget build(BuildContext context) {
    final step = _tile - _overlap;
    return SizedBox(
      width: _tile + step * (photos.length - 1),
      height: _tile + 8, // mt-2
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < photos.length; i++)
            Positioned(
              left: step * i,
              top: 8,
              child: Transform.rotate(
                angle: photos[i].$3 * math.pi / 180,
                child: _PhotoTile(id: photos[i].$1, label: photos[i].$2, size: _photo),
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final String id;
  final String label;
  final double size;

  const _PhotoTile({required this.id, required this.label, required this.size});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(width: size, height: size, color: const Color(0xFF14261C));
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: LandingColors.surface2,
        border: Border.all(color: LandingColors.line),
        boxShadow: const [
          BoxShadow(color: Color(0x1A000000), blurRadius: 15, offset: Offset(0, 10), spreadRadius: -3),
          BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 4), spreadRadius: -4),
        ],
      ),
      child: Image.network(
        "https://images.unsplash.com/$id?q=80&w=600&auto=format&fit=crop",
        width: size,
        height: size,
        fit: BoxFit.cover,
        semanticLabel: label,
        loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
        errorBuilder: (context, error, stack) => placeholder,
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  const _SearchCard();

  @override
  Widget build(BuildContext context) {
    return SolutionCard(
      title: "Pencarian Komoditas Cerdas",
      description: "Temukan kebutuhan panen dan bibit tanaman dengan pencarian berbasis bahasa sehari-hari.",
      visual: Padding(
        padding: const EdgeInsets.only(top: 32), // mt-8
        child: Container(
          height: 288, // h-72
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(border: Border.all(color: LandingColors.line)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset("assets/images/farmer-card.png", fit: BoxFit.cover, semanticLabel: "Pencarian Komoditas"),
              // bg-gradient-to-t from-black/80 via-black/20 to-transparent
              const EdgeFade(
                from: Alignment.bottomCenter,
                colors: [Color(0xCC000000), Color(0x33000000), Color(0x00000000)],
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Text(
                  "Katalog Tervalidasi",
                  style: LandingText.sansStyle(12, color: Colors.white.withValues(alpha: 0.7)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Penanda sama dengan web: Jakarta, Depok, Bandung.
const _globeMarkers = [
  GlobeMarker(-6.2088, 106.8456, 0.08),
  GlobeMarker(-6.4025, 106.7942, 0.06),
  GlobeMarker(-6.9175, 107.6191, 0.05),
];

class _MapCard extends StatelessWidget {
  const _MapCard();

  @override
  Widget build(BuildContext context) {
    return SolutionCard(
      title: "Peta Kebun & Titik Pengambilan",
      description:
          "Temukan lokasi kebun komunitas, kebun petani mitra, serta titik pengambilan hasil panen terdekat dari "
          "lokasi Anda.",
      visual: Padding(
        padding: const EdgeInsets.only(top: 24), // mt-6
        child: ClipRect(
          child: SizedBox(
            height: 288, // h-72
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // canvas 480px di -right-8 -bottom-52
                Positioned(
                  right: -32,
                  bottom: -208,
                  width: 480,
                  height: 480,
                  child: ExcludeSemantics(child: DottedGlobe(markers: _globeMarkers)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
