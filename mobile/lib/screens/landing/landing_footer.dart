import "package:material_ui/material_ui.dart";

import "hero_section.dart";
import "landing_style.dart";

/// Footer besar landing, padanan `api/templates/includes/footer.html`.
class LandingFooter extends StatelessWidget {
  const LandingFooter({super.key});

  static const double _imageHeight = 600; // h-[600px]
  static const double _overlap = 96; // -mt-24

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(left: 0, right: 0, bottom: 0, height: _imageHeight, child: const _FooterImage()),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              // pt-24 px-4, pb-16
              padding: const EdgeInsets.fromLTRB(16, 96, 16, 64),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Cultivating A Sustainable\nFuture Together",
                    style: LandingText.displayStyle(30).copyWith(height: 1.25),
                  ),
                  const SizedBox(height: 32),
                  const SubscribeField(),
                ],
              ),
            ),
            const SizedBox(height: _imageHeight - _overlap),
          ],
        ),
      ],
    );
  }
}

class _FooterImage extends StatelessWidget {
  const _FooterImage();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColorFiltered(
            colorFilter: cssBrightnessContrast(0.7, 1.05),
            child: Image.asset("assets/images/footer.jpg", fit: BoxFit.cover, alignment: Alignment.bottomCenter),
          ),
          // h-96 bg-gradient-to-b from-canvas via-canvas/80 to-transparent
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 384,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    LandingColors.canvas,
                    LandingColors.canvas.withValues(alpha: 0.8),
                    LandingColors.canvas.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          // h-40 bg-gradient-to-t from-canvas to-transparent
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 160,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [LandingColors.canvas, LandingColors.canvas.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          // Watermark "Urban Harvest": text-6xl white/15, bottom-16, tanpa wrap.
          // Area dibuat lebih lebar dari layar supaya teks tidak terpotong/terbungkus.
          Positioned(
            left: -200,
            right: -200,
            bottom: 64,
            child: Text(
              "Urban Harvest",
              softWrap: false,
              textAlign: TextAlign.center,
              style: LandingText.displayStyle(60, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.15))
                  .copyWith(
                    height: 1,
                    shadows: const [Shadow(color: Color(0x40000000), blurRadius: 25, offset: Offset(0, 25))],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Form langganan pill kaca, memakai ukuran `sm:` web (teks 14px, `.btn` normal)
/// supaya target sentuh di ponsel cukup besar. Sama seperti web (`onsubmit="event.preventDefault()"`),
/// form ini belum terhubung ke backend, jadi kirim hanya menutup keyboard.
class SubscribeField extends StatefulWidget {
  const SubscribeField({super.key});

  @override
  State<SubscribeField> createState() => _SubscribeFieldState();
}

class _SubscribeFieldState extends State<SubscribeField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _submit() => _focus.unfocus();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 448), // max-w-md
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(6), // p-1.5
        decoration: ShapeDecoration(
          color: LandingColors.glass,
          shape: StadiumBorder(
            side: BorderSide(color: _focus.hasFocus ? LandingColors.focus : LandingColors.glassBorder),
          ),
        ),
        child: Row(
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 16, right: 8),
              child: Icon(Icons.mail_outline_rounded, size: 20, color: LandingColors.muted),
            ),
            Expanded(
              child: TextField(
                focusNode: _focus,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                cursorColor: Colors.white,
                style: LandingText.sansStyle(14),
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  hintText: "Alamat Email Anda",
                  hintStyle: LandingText.sansStyle(14, color: LandingColors.muted),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                ),
              ),
            ),
            PillButton(label: "Berlangganan", onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
