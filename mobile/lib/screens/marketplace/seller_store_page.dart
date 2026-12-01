import "package:material_ui/material_ui.dart";
import "../../models/product.dart";
import "../../utils/api.dart";
import "../../widgets/market_theme.dart";
import "../../widgets/product_card.dart";
import "product_detail_page.dart";

class SellerStorePage extends StatefulWidget {
  final String username;

  const SellerStorePage({super.key, required this.username});

  @override
  State<SellerStorePage> createState() => _SellerStorePageState();
}

class _SellerStorePageState extends State<SellerStorePage> {
  Map<String, dynamic>? _data;
  List<Product> _products = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.get("/marketplace/api/sellers/${widget.username}/");
      setState(() {
        _data = data;
        _products = (data["results"] as List).map((e) => Product.fromJson(e)).toList();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: Scaffold(
        appBar: AppBar(title: const Text("Toko")),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    if (_error != null) return Center(child: Text(_error!, textAlign: TextAlign.center));
    if (_data == null) return const Center(child: CircularProgressIndicator());

    final merchant = _data!["merchant"];
    final name = merchant != null ? merchant["name"] : _data!["seller"];
    final rating = _data!["rating_avg"];

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white12,
                      child: Text(
                        name.toString()[0].toUpperCase(),
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          Text(
                            "@${_data!["seller"]}",
                            style: const TextStyle(color: MarketColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (merchant != null && merchant["description"].toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(merchant["description"], style: const TextStyle(color: MarketColors.body)),
                ],
                if (merchant != null && merchant["location"].toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 16, color: MarketColors.muted),
                      const SizedBox(width: 4),
                      Text(merchant["location"], style: const TextStyle(color: MarketColors.muted)),
                    ],
                  ),
                ],
                if (merchant != null && merchant["contact"].toString().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 16, color: MarketColors.muted),
                      const SizedBox(width: 4),
                      Text(merchant["contact"], style: const TextStyle(color: MarketColors.muted)),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    _stat("${_data!["product_count"]}", "Produk"),
                    _stat("${_data!["sold_total"]}", "Terjual"),
                    _stat(rating == null ? "-" : (rating as num).toStringAsFixed(1), "Rating"),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_products.isEmpty)
          const SliverFillRemaining(
            child: Center(child: Text("Belum ada produk.", style: TextStyle(color: MarketColors.muted))),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 4 / 5.5,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => ProductCard(
                  product: _products[index],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProductDetailPage(productId: _products[index].id),
                    ),
                  ),
                ),
                childCount: _products.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Card(
        margin: const EdgeInsets.only(right: 8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
