import "package:material_ui/material_ui.dart";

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
