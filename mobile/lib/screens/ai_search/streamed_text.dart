import "dart:async";

import "package:material_ui/material_ui.dart";

/// Teks yang muncul bertahap kata demi kata, padanan `streamText()` di web.
///
/// Bila [animate] false atau animasi sistem dimatikan, teks langsung tampil
/// utuh dan [onDone] dipanggil pada frame berikutnya.
class StreamedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final bool animate;
  final VoidCallback? onDone;

  /// Jeda antar-langkah; tiap langkah menambah dua token, sama dengan web.
  static const Duration step = Duration(milliseconds: 28);
  static final RegExp _token = RegExp(r"\S+\s*|\s+");

  const StreamedText({super.key, required this.text, this.style, this.animate = true, this.onDone});

  @override
  State<StreamedText> createState() => _StreamedTextState();
}

class _StreamedTextState extends State<StreamedText> {
  late final List<String> _tokens = StreamedText._token.allMatches(widget.text).map((m) => m[0]!).toList();
  Timer? _timer;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    final reduceMotion = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (!widget.animate || reduceMotion || _tokens.isEmpty) {
      _shown = _tokens.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone?.call());
      return;
    }
    _timer = Timer.periodic(StreamedText.step, (timer) {
      setState(() => _shown = (_shown + 2).clamp(0, _tokens.length));
      if (_shown >= _tokens.length) {
        timer.cancel();
        widget.onDone?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Text(_tokens.take(_shown).join(), style: widget.style),
    );
  }
}

/// Muncul dengan fade dan geser ke atas, padanan kelas `animate-fade-up`.
class FadeUp extends StatelessWidget {
  final Widget child;

  const FadeUp({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, 12 * (1 - value)), child: child),
      ),
    );
  }
}
