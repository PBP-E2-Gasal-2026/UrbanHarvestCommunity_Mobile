import "package:material_ui/material_ui.dart";
import "../../models/product.dart";
import "../../utils/api.dart";
import "../../utils/format.dart";
import "../../widgets/market_theme.dart";
import "cart_page.dart";
import "seller_store_page.dart";

class ProductDetailPage extends StatefulWidget {
  final int productId;

  const ProductDetailPage({super.key, required this.productId});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Product? _product;
  String? _error;
  int _quantity = 1;
  int _photoIndex = 0;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.get("/marketplace/api/products/${widget.productId}/");
      final product = Product.fromJson(data);
      setState(() {
        _product = product;
        _quantity = product.minOrder;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _addToCart({bool buyNow = false}) async {
    setState(() => _sending = true);
    try {
      final path = buyNow ? "buy-now" : "add";
      final data = await Api.post("/marketplace/api/cart/$path/${widget.productId}/", {"quantity": _quantity});
      if (!mounted) return;
      if (buyNow) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const CartPage()));
      } else {
        showMessage(context, data["message"]);
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Detail Produk"),
          actions: [
            IconButton(
              icon: const Icon(Icons.shopping_bag_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CartPage()),
              ),
            ),
          ],
        ),
        body: _body(),
        bottomNavigationBar: _product == null ? null : _bottomBar(),
      ),
    );
  }

  Widget _body() {
    if (_error != null) return Center(child: Text(_error!));
    if (_product == null) return const Center(child: CircularProgressIndicator());
    final p = _product!;
    final photos = p.gallery.isNotEmpty ? p.gallery : [Api.imageUrl(p.imageUrl)];

    return ListView(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Stack(
            children: [
              PageView.builder(
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => _photoIndex = i),
                itemBuilder: (context, i) => ProductImage(url: photos[i], name: p.name, fontSize: 120),
              ),
              if (photos.length > 1)
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      photos.length,
                      (i) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _photoIndex ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _photoIndex ? Colors.white : Colors.white38,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.category.name.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  color: MarketColors.brandSoft,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(p.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  text: rupiah(p.price),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: MarketColors.brandSoft),
                  children: [
                    TextSpan(
                      text: " / ${p.unit}",
                      style: const TextStyle(fontSize: 14, color: MarketColors.muted, fontWeight: FontWeight.normal),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.star_rounded, size: 18, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(
                    p.ratingAvg == null ? "Belum ada ulasan" : "${p.ratingAvg} (${p.ratingCount} ulasan)",
                    style: const TextStyle(color: MarketColors.body),
                  ),
                  const SizedBox(width: 12),
                  Text("Terjual ${p.soldCount}", style: const TextStyle(color: MarketColors.muted)),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.white12,
                    child: Text(p.merchant.isEmpty ? "?" : p.merchant[0].toUpperCase()),
                  ),
                  title: Text(p.merchant, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(p.location, style: const TextStyle(color: MarketColors.muted)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: p.seller.isEmpty
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => SellerStorePage(username: p.seller)),
                          ),
                ),
              ),
              const SizedBox(height: 16),
              _info("Stok", p.isAvailable ? "${p.stock} ${p.unit}" : "Habis"),
              _info("Minimal pembelian", "${p.minOrder} ${p.unit}"),
              _info("Tanggal panen", tanggal(p.harvestedAt)),
              _info("Titik pengambilan", p.pickupAddress.isEmpty ? p.location : p.pickupAddress),
              if (p.pickupNotes.isNotEmpty) _info("Catatan", p.pickupNotes),
              const SizedBox(height: 16),
              const Text("Deskripsi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                p.description.isEmpty ? "Produk segar dari kebun urban." : p.description,
                style: const TextStyle(color: MarketColors.body, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(color: MarketColors.muted)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    final p = _product!;
    if (!p.isAvailable) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            "Stok produk ini sedang habis.",
            textAlign: TextAlign.center,
            style: TextStyle(color: MarketColors.danger),
          ),
        ),
      );
    }
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: MarketColors.surface,
          border: Border(top: BorderSide(color: MarketColors.line)),
        ),
        child: Row(
          children: [
            QuantityStepper(
              value: _quantity,
              min: p.minOrder,
              max: p.stock,
              onChanged: (value) => setState(() => _quantity = value),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: _sending ? null : () => _addToCart(),
                child: const Text("+ Keranjang"),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: _sending ? null : () => _addToCart(buyNow: true),
                child: const Text("Beli"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const QuantityStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove, size: 18),
            onPressed: value > min ? () => onChanged(value - 1) : null,
          ),
          Text("$value", style: const TextStyle(fontWeight: FontWeight.w600)),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add, size: 18),
            onPressed: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}
