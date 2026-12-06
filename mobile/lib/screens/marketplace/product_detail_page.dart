import "package:flutter_map/flutter_map.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";

import "../../models/product.dart";
import "../../utils/api.dart";
import "../../utils/format.dart";
import "../../widgets/market_theme.dart";
import "../login.dart";
import "../../widgets/market_map.dart";
import "../../widgets/product_card.dart";
import "../map.dart";
import "cart_page.dart";
import "product_form_page.dart";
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
  bool _isOwner = false;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.get("/marketplace/api/products/${widget.productId}/");
      final product = Product.fromJson(data);
      final username = await Api.getUsername();
      setState(() {
        _product = product;
        _quantity = product.minOrder;
        _isOwner = username != null && username == product.seller;
        _loggedIn = username != null;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _edit() async {
    try {
      final data = await Api.get("/marketplace/api/my-products/${widget.productId}/");
      if (!mounted) return;
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (context) => ProductFormPage(product: Product.fromJson(data))),
      );
      if (saved == true) _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  void _openProduct(Product product) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailPage(productId: product.id)));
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
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const GlassBlur(),
          title: const Text("Detail Produk"),
          actions: [
            IconButton(
              icon: const Icon(Icons.shopping_bag_outlined),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CartPage())),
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
    final photos = p.gallery.isNotEmpty ? p.gallery.map(Api.imageUrl).toList() : [Api.imageUrl(p.imageUrl)];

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
              if (p.latitude != null && p.longitude != null)
                _pickupMap(p)
              else
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    "Penjual belum menandai titik di peta.",
                    style: TextStyle(color: MarketColors.muted, fontSize: 13),
                  ),
                ),
              const SizedBox(height: 16),
              const Text("Deskripsi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                p.description.isEmpty ? "Produk segar dari kebun urban." : p.description,
                style: const TextStyle(color: MarketColors.body, height: 1.5),
              ),
              const SizedBox(height: 24),
              _reviews(p),
            ],
          ),
        ),
        if (p.sellerProducts.isNotEmpty) _related("Produk lain dari ${p.merchant}", p.sellerProducts),
        if (p.similarProducts.isNotEmpty) _related("Produk serupa", p.similarProducts),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _pickupMap(Product p) {
    final point = LatLng(p.latitude!, p.longitude!);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 180,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: point,
                  initialZoom: 15,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag),
                ),
                children: [
                  osmTiles(),
                  MarkerLayer(markers: [pinAt(point)]),
                  mapAttribution(),
                ],
              ),
            ),
          ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse("https://www.google.com/maps/dir/?api=1&destination=${p.latitude},${p.longitude}"),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.directions_outlined, color: MarketColors.brandSoft),
                label: const Text("Petunjuk arah", style: TextStyle(color: MarketColors.brandSoft)),
              ),
              TextButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MapPage())),
                icon: const Icon(Icons.map_outlined, color: MarketColors.brandSoft),
                label: const Text("Lihat di Peta Kebun", style: TextStyle(color: MarketColors.brandSoft)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reviews(Product p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Ulasan (${p.ratingCount})", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (p.reviews.isEmpty)
          const Text("Belum ada ulasan untuk produk ini.", style: TextStyle(color: MarketColors.muted))
        else
          ...p.reviews.map(
            (r) => Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: MarketColors.surface2, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(r.buyer, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(tanggal(r.createdAt), style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  StarRow(rating: r.rating),
                  if (r.comment.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r.comment, style: const TextStyle(color: MarketColors.body)),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _related(String title, List<Product> products) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 230,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: products.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: 165,
                child: ProductCard(product: products[index], onTap: () => _openProduct(products[index])),
              ),
            ),
          ),
        ],
      ),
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
    if (_isOwner) {
      return GlassBar(
        child: ElevatedButton.icon(
          onPressed: _edit,
          icon: const Icon(Icons.edit_outlined),
          label: const Text("Edit Produk"),
        ),
      );
    }
    if (!p.isAvailable) {
      return const GlassBar(
        child: Text(
          "Stok produk ini sedang habis.",
          textAlign: TextAlign.center,
          style: TextStyle(color: MarketColors.danger),
        ),
      );
    }
    if (!_loggedIn) {
      return GlassBar(
        child: ElevatedButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const Login())),
          child: const Text("Masuk untuk membeli"),
        ),
      );
    }
    return GlassBar(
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
            child: OutlinedButton(onPressed: _sending ? null : () => _addToCart(), child: const Text("+ Keranjang")),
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

class StarRow extends StatelessWidget {
  final int rating;
  final double size;

  const StarRow({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(i < rating ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: Colors.amber),
      ),
    );
  }
}
