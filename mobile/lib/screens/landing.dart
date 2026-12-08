import "dart:ui";

import "package:material_ui/material_ui.dart";

import "../widgets/left_drawer.dart";
import "landing/hero_section.dart";
import "landing/landing_footer.dart";
import "landing/landing_style.dart";
import "landing/solutions_section.dart";
import "main_shell.dart";

/// Landing page, padanan `api/templates/landing.html`.
class Landing extends StatelessWidget {
  const Landing({super.key});

  void _openMarketplace(BuildContext context) {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MainShell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LandingColors.canvas,
      drawer: const LeftDrawer(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Seperti header web (absolute, pt-5 px-4): ikut ter-scroll bersama hero.
            Stack(
              children: [
                HeroSection(onExplore: () => _openMarketplace(context)),
                Positioned(top: MediaQuery.paddingOf(context).top + 20, right: 16, child: const _MenuButton()),
              ],
            ),
            const SolutionsSection(),
            const LandingFooter(),
          ],
        ),
      ),
    );
  }
}

/// Tombol menu kaca seperti `#mobile-menu-btn` di web; membuka drawer aplikasi.
class _MenuButton extends StatelessWidget {
  const _MenuButton();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: const Color(0x66000000),
          shape: const StadiumBorder(side: BorderSide(color: LandingColors.glassBorder)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => Scaffold.of(context).openDrawer(),
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.menu, size: 20, color: Colors.white, semanticLabel: "Buka menu"),
            ),
          ),
        ),
      ),
    );
  }
}
