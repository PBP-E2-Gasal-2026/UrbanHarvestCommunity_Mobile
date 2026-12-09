import "package:material_ui/material_ui.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../widgets/market_theme.dart";
import "landing.dart";
import "landing/landing_style.dart";
import "main_shell.dart";

/// Layar pembuka saat aplikasi dibuka: logo, nama aplikasi, dan bilah muat.
///
/// Selama tampil, splash membaca apakah pengguna sudah pernah melewati
/// landing. Pembukaan pertama diarahkan ke [Landing], selanjutnya langsung
/// ke [MainShell].
class SplashScreen extends StatefulWidget {
  /// Lama minimal splash tampil, supaya animasi logo sempat selesai.
  static const minDuration = Duration(milliseconds: 1800);

  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, 0.7, curve: Curves.easeOutBack),
  ).drive(Tween(begin: 0.8, end: 1));
  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0, 0.5, curve: Curves.easeOut),
  );
  late final Animation<double> _textFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.35, 1, curve: Curves.easeOut),
  );
  late final Animation<Offset> _textSlide = _textFade.drive(Tween(begin: const Offset(0, 0.3), end: Offset.zero));

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else if (!_intro.isAnimating && _intro.value == 0) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final results = await Future.wait<Object?>([
      SharedPreferences.getInstance().then((prefs) => prefs.getBool(Landing.introSeenKey) ?? false),
      Future<void>.delayed(SplashScreen.minDuration),
    ]);
    if (!mounted) return;
    final introSeen = results.first! as bool;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) => introSeen ? const MainShell() : const Landing(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _logoFade,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: MarketColors.brand.withValues(alpha: 0.35),
                              blurRadius: 48,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          "assets/images/logo.png",
                          width: 112,
                          height: 112,
                          semanticLabel: "Logo Urban Harvest Community",
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _textFade,
                    child: SlideTransition(
                      position: _textSlide,
                      child: Column(
                        children: [
                          Text(
                            "Urban Harvest",
                            textAlign: TextAlign.center,
                            style: LandingText.displayStyle(34, weight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          // letterSpacing juga menambah jarak setelah huruf terakhir;
                          // padding kiri yang sama membuat kata ini tetap di tengah.
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              "COMMUNITY",
                              style: LandingText.sansStyle(
                                12,
                                weight: FontWeight.w600,
                                color: MarketColors.brandSoft,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                  child: FadeTransition(
                    opacity: _textFade,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 120,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              minHeight: 3,
                              color: MarketColors.brandSoft,
                              backgroundColor: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          "Menumbuhkan pangan kota bersama",
                          textAlign: TextAlign.center,
                          style: LandingText.sansStyle(13, color: MarketColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
