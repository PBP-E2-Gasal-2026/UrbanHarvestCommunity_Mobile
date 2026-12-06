import "package:material_ui/material_ui.dart";

import "../../models/cart.dart";
import "../../utils/api.dart";
import "../../utils/format.dart";
import "../../widgets/market_theme.dart";
import "../marketplace.dart";
import "orders_page.dart";
import "product_detail_page.dart";
import "seller_store_page.dart";

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  Cart? _cart;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.get("/marketplace/api/cart/");
      setState(() {
        _cart = Cart.fromJson(data);
        _error = null;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _run(Future<dynamic> Function() action) async {
    setState(() => _busy = true);
    try {
      final data = await action();
      if (data is Map<String, dynamic> && data["items"] != null) {
        setState(() => _cart = Cart.fromJson(data));
      } else {
        await _load();
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _select(CartItem item, bool selected) {
    _run(() => Api.post("/marketplace/api/cart/select/", {"target": "item", "id": item.id, "selected": selected}));
  }

  void _selectSeller(int sellerId, bool selected) {
    _run(() => Api.post("/marketplace/api/cart/select/", {"target": "seller", "id": sellerId, "selected": selected}));
  }

  void _selectAll(bool selected) {
    _run(() => Api.post("/marketplace/api/cart/select/", {"target": "all", "selected": selected}));
  }

  void _updateQuantity(CartItem item, int quantity) {
    _run(() => Api.patch("/marketplace/api/cart/items/${item.id}/", {"quantity": quantity}));
  }

  void _remove(CartItem item) {
    _run(() => Api.delete("/marketplace/api/cart/items/${item.id}/"));
  }

  Future<void> _checkout() async {
    final noteController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: marketTheme,
        child: AlertDialog(
          title: const Text("Buat Pesanan"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Total ${rupiah(_cart!.total)}"),
              const SizedBox(height: 4),
              const Text(
                "Pembayaran dilakukan saat mengambil barang di lokasi penjual.",
                style: TextStyle(color: MarketColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(hintText: "Catatan untuk penjual (opsional)"),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text("Pesan")),
          ],
        ),
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    try {
      final data = await Api.post("/marketplace/api/checkout/", {"note": noteController.text});
      if (!mounted) return;
      final count = (data["orders"] as List).length;
      showMessage(context, "$count pesanan berhasil dibuat.");
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const OrdersPage()));
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(flexibleSpace: const GlassBlur(), title: const Text("Keranjang")),
        body: _body(),
        bottomNavigationBar: _cart == null || _cart!.items.isEmpty ? null : _bottomBar(),
      ),
    );
  }

  Widget _body() {
    if (_error != null) return Center(child: Text(_error!, textAlign: TextAlign.center));
    if (_cart == null) return const Center(child: CircularProgressIndicator());
    if (_cart!.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shopping_bag_outlined, size: 64, color: MarketColors.muted),
            const SizedBox(height: 12),
            const Text("Keranjangmu masih kosong.", style: TextStyle(color: MarketColors.muted)),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                Navigator.popUntil(context, (route) => route.isFirst);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const Marketplace()));
              },
              child: const Text("Jelajahi marketplace"),
            ),
          ],
        ),
      );
    }
    final allSelected = _cart!.items.every((item) => item.selected);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: allSelected,
            onChanged: _busy ? null : (value) => _selectAll(value ?? false),
            title: Text("Pilih semua (${_cart!.count})"),
          ),
          ..._groups().map(_groupCard),
        ],
      ),
    );
  }

  List<List<CartItem>> _groups() {
    final groups = <int, List<CartItem>>{};
    for (final item in _cart!.items) {
      groups.putIfAbsent(item.sellerId, () => []).add(item);
    }
    return groups.values.toList();
  }

  Widget _groupCard(List<CartItem> items) {
    final first = items.first;
    final allSelected = items.every((item) => item.selected);
    final subtotal = items.where((item) => item.selected).fold(0, (sum, item) => sum + item.subtotal);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Checkbox(
                  value: allSelected,
                  onChanged: _busy ? null : (value) => _selectSeller(first.sellerId, value ?? false),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SellerStorePage(username: first.seller)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.storefront_outlined, size: 18, color: MarketColors.brandSoft),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            first.product.merchant,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Icon(Icons.chevron_right, size: 18, color: MarketColors.muted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 8),
            ...items.map(_itemRow),
            Align(
              alignment: Alignment.centerRight,
              child: Text("Subtotal ${rupiah(subtotal)}", style: const TextStyle(color: MarketColors.muted)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemRow(CartItem item) {
    final p = item.product;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: item.selected,
            onChanged: _busy || !p.isAvailable ? null : (value) => _select(item, value ?? false),
          ),
          GestureDetector(
            onTap: () =>
                Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailPage(productId: p.id))),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 72,
                height: 72,
                child: ProductImage(url: Api.imageUrl(p.imageUrl), name: p.name, fontSize: 28),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text("${rupiah(p.price)} / ${p.unit}", style: const TextStyle(color: MarketColors.brandSoft)),
                if (!p.isAvailable)
                  const Text("Stok habis", style: TextStyle(color: MarketColors.danger, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    QuantityStepper(
                      value: item.quantity,
                      min: p.minOrder,
                      max: p.stock < item.quantity ? item.quantity : p.stock,
                      onChanged: (value) => _updateQuantity(item, value),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: MarketColors.muted),
                      onPressed: _busy ? null : () => _remove(item),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    return GlassBar(
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Total", style: TextStyle(color: MarketColors.muted)),
                Text(
                  rupiah(_cart!.total),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: MarketColors.brandSoft),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: _busy || _cart!.selectedCount == 0 ? null : _checkout,
            child: Text("Checkout (${_cart!.selectedCount})"),
          ),
        ],
      ),
    );
  }
}
