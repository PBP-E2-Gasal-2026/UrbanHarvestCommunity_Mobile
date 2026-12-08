import "package:material_ui/material_ui.dart";

import "../../models/ai_search.dart";
import "../../utils/api.dart";
import "../../utils/format.dart";
import "../../widgets/market_theme.dart";
import "../marketplace/product_detail_page.dart";

/// Kartu produk hasil AI Search, padanan `llm_searching/card.html`.
class ProductResultCard extends StatelessWidget {
  final AiProduct product;

  const ProductResultCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailPage(productId: product.id))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ProductImage(url: Api.imageUrl(product.imageUrl), name: product.name, fontSize: 48),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.categoryName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: MarketColors.brandSoft,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${rupiah(product.price)}/${product.unit}",
                    style: TextStyle(fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.9)),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      text: "${product.location} · ",
                      children: [
                        TextSpan(
                          text: product.isAvailable ? "Stok: ${product.stock}" : "Habis",
                          style: product.isAvailable ? null : const TextStyle(color: MarketColors.danger),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: MarketColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Deretan hasil produk yang bisa digeser horizontal di dalam giliran chat.
class ProductResultStrip extends StatelessWidget {
  final List<AiProduct> products;

  const ProductResultStrip({super.key, required this.products});

  static const double _cardWidth = 220;
  static const double _height = 316;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: products.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) => SizedBox(
          width: _cardWidth,
          child: ProductResultCard(product: products[index]),
        ),
      ),
    );
  }
}
