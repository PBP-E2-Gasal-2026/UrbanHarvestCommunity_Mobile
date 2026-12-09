import "package:material_ui/material_ui.dart";

import "../../widgets/market_theme.dart";

/// Contoh pertanyaan, sama dengan tombol `data-example` di web.
const aiSearchExamples = <(IconData, String)>[
  (Icons.eco_outlined, "Sayur di bawah Rp20.000"),
  (Icons.spa_outlined, "Bibit cabai yang masih ada stok"),
  (Icons.place_outlined, "Kompos di sekitar Bogor"),
  (Icons.sell_outlined, "Buah segar paling murah"),
];

/// Tampilan awal sebelum ada percakapan.
class ChatIntro extends StatelessWidget {
  final ValueChanged<String> onExample;
  final VoidCallback onOpenMarketplace;

  const ChatIntro({super.key, required this.onExample, required this.onOpenMarketplace});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Tanya. Temukan. Panen.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                height: 1.15,
                fontWeight: FontWeight.w600,
                letterSpacing: -1,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Cari hasil kebun nyata di marketplace, cukup dengan bertanya.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: MarketColors.muted),
            ),
            const SizedBox(height: 28),
            Semantics(
              label: "Contoh pertanyaan",
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (icon, text) in aiSearchExamples)
                    ActionChip(
                      avatar: Icon(icon, size: 16, color: MarketColors.body),
                      label: Text(text, style: const TextStyle(color: MarketColors.body, fontSize: 13)),
                      onPressed: () => onExample(text),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text.rich(
              TextSpan(
                text: "Hasil selalu berasal dari produk nyata di ",
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: GestureDetector(
                      onTap: onOpenMarketplace,
                      child: const Text(
                        "marketplace",
                        style: TextStyle(
                          fontSize: 12,
                          color: MarketColors.body,
                          decoration: TextDecoration.underline,
                          decorationColor: MarketColors.body,
                        ),
                      ),
                    ),
                  ),
                  const TextSpan(text: "."),
                ],
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: MarketColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
