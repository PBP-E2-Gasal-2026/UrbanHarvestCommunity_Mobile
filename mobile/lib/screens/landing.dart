import "package:material_ui/material_ui.dart";
import "package:shared_preferences/shared_preferences.dart";

import "landing/hero_section.dart";
import "landing/landing_footer.dart";
import "landing/landing_style.dart";
import "landing/solutions_section.dart";
import "main_shell.dart";

/// Landing page, padanan `api/templates/landing.html`.
///
/// Hanya tampil pada pembukaan pertama (lihat `SplashScreen`); setelah CTA
/// ditekan, aplikasi berikutnya langsung dibuka di bottom navigation.
class Landing extends StatelessWidget {
  /// Kunci SharedPreferences yang menandai landing sudah pernah dilewati.
  static const introSeenKey = "intro_seen";

  const Landing({super.key});

  Future<void> _openMarketplace(BuildContext context) async {
    final navigator = Navigator.of(context);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(introSeenKey, true);
    navigator.pushReplacement(MaterialPageRoute(builder: (context) => const MainShell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LandingColors.canvas,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeroSection(onExplore: () => _openMarketplace(context)),
            const SolutionsSection(),
            const LandingFooter(),
          ],
        ),
      ),
    );
  }
}
