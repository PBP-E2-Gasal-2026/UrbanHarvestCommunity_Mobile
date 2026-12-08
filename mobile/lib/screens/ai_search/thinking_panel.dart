import "package:material_ui/material_ui.dart";

import "../../models/ai_search.dart";
import "../../utils/format.dart";
import "../../widgets/market_theme.dart";

/// Ringkasan cara AI menafsirkan permintaan, sama dengan `interpretation()` di web.
List<String> interpretFilters(AiSearchFilters filters, {bool degraded = false}) {
  final lines = <String>[];
  if (filters.keyword.isNotEmpty) lines.add("Kata kunci: ${filters.keyword}");
  if (filters.categories.isNotEmpty) lines.add("Kategori: ${filters.categories.join(", ")}");
  if (filters.location.isNotEmpty) lines.add("Lokasi: ${filters.location}");
  if (filters.minPrice != null) lines.add("Harga minimum: ${rupiah(filters.minPrice!)}");
  if (filters.maxPrice != null) lines.add("Harga maksimum: ${rupiah(filters.maxPrice!)}");
  if (filters.inStock) lines.add("Hanya produk yang tersedia");
  if (filters.sort == "price_asc") lines.add("Urutkan dari harga termurah");
  if (filters.sort == "price_desc") lines.add("Urutkan dari harga tertinggi");
  if (degraded) lines.add("Rekomendasi AI belum tersedia, memakai hasil filter");
  if (lines.isEmpty) lines.add("Membaca permintaan dan mencocokkannya dengan katalog");
  return lines;
}

/// Label "Berpikir" yang bisa dibuka untuk melihat interpretasi filter.
class ThinkingPanel extends StatefulWidget {
  /// Label selama job berjalan, misalnya "Berpikir".
  final String label;
  final bool loading;
  final bool failed;
  final List<String> lines;

  const ThinkingPanel({
    super.key,
    required this.label,
    required this.loading,
    required this.failed,
    this.lines = const [],
  });

  @override
  State<ThinkingPanel> createState() => _ThinkingPanelState();
}

class _ThinkingPanelState extends State<ThinkingPanel> with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(ThinkingPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final reduceMotion = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (widget.loading && !reduceMotion) {
      if (!_shimmer.isAnimating) _shimmer.repeat();
    } else {
      _shimmer.stop();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expandable = !widget.loading && widget.lines.isNotEmpty;
    final text = widget.loading ? widget.label : (widget.failed ? "Tidak dapat memproses" : "Selesai berpikir");
    const style = TextStyle(color: MarketColors.muted, fontSize: 14);

    Widget label = Text(text, style: style);
    if (widget.loading) {
      label = AnimatedBuilder(
        animation: _shimmer,
        child: label,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            final t = _shimmer.value * 2 - 0.5;
            return LinearGradient(
              colors: const [MarketColors.muted, Colors.white, MarketColors.muted],
              stops: [t - 0.3, t, t + 0.3].map((s) => s.clamp(0.0, 1.0)).toList(),
            ).createShader(bounds);
          },
          child: child,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: expandable,
          expanded: expandable ? _open : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: expandable ? () => setState(() => _open = !_open) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  label,
                  if (expandable) ...[
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _open ? 0.25 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: const Icon(Icons.chevron_right_rounded, size: 18, color: MarketColors.muted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topLeft,
          child: !_open || !expandable
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8, left: 2),
                  padding: const EdgeInsets.only(left: 12),
                  decoration: const BoxDecoration(
                    border: Border(left: BorderSide(color: MarketColors.line)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in widget.lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(line, style: style),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
