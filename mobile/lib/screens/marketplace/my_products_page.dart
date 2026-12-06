import "package:material_ui/material_ui.dart";

import "../../models/product.dart";
import "../../utils/api.dart";
import "../../utils/format.dart";
import "../../widgets/market_theme.dart";
import "seller_store_page.dart";
import "sales_page.dart";
import "product_detail_page.dart";
import "product_form_page.dart";

class MyProductsPage extends StatefulWidget {
  const MyProductsPage({super.key});

  @override
  State<MyProductsPage> createState() => _MyProductsPageState();
}

class _MyProductsPageState extends State<MyProductsPage> {
  List<Product> _active = [];
  List<Product> _archived = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await Api.get("/marketplace/api/my-products/");
      setState(() {
        _active = (data["active"] as List).map((e) => Product.fromJson(e)).toList();
        _archived = (data["archived"] as List).map((e) => Product.fromJson(e)).toList();
        _error = null;
      });
    } catch (e) {
      setState(() => _error = e is ApiException && e.status == 403 ? "Halaman ini khusus penjual." : e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleArchive(Product product) async {
    try {
      await Api.post("/marketplace/api/my-products/${product.id}/archive/");
      if (mounted) showMessage(context, product.isActive ? "Produk diarsipkan." : "Produk ditampilkan lagi.");
      _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _delete(Product product) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: marketTheme,
        child: AlertDialog(
          title: const Text("Hapus produk?"),
          content: Text("${product.name} akan dihapus permanen."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Hapus", style: TextStyle(color: MarketColors.danger)),
            ),
          ],
        ),
      ),
    );
    if (yes != true) return;
    try {
      await Api.delete("/marketplace/api/my-products/${product.id}/");
      if (mounted) showMessage(context, "Produk dihapus.");
      _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _openForm([Product? product]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => ProductFormPage(product: product)),
    );
    if (saved == true) _load();
  }

  Future<void> _openStore() async {
    final username = await Api.getUsername();
    if (username == null || !mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (context) => SellerStorePage(username: username)));
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            flexibleSpace: const GlassBlur(),
            title: const Text("Produk Saya"),
            actions: [
              IconButton(tooltip: "Lihat toko", icon: const Icon(Icons.storefront_outlined), onPressed: _openStore),
              IconButton(
                tooltip: "Pesanan masuk",
                icon: const Icon(Icons.receipt_long_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SalesPage())),
              ),
            ],
            bottom: TabBar(
              indicatorColor: MarketColors.brandSoft,
              labelColor: Colors.white,
              unselectedLabelColor: MarketColors.muted,
              tabs: [
                Tab(text: "Aktif (${_active.length})"),
                Tab(text: "Diarsipkan (${_archived.length})"),
              ],
            ),
          ),
          floatingActionButton: _error == null
              ? FloatingActionButton.extended(
                  backgroundColor: MarketColors.brand,
                  foregroundColor: Colors.white,
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add),
                  label: const Text("Tambah Produk"),
                )
              : null,
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!, textAlign: TextAlign.center))
              : TabBarView(children: [_list(_active), _list(_archived)]),
        ),
      ),
    );
  }

  Widget _list(List<Product> products) {
    if (products.isEmpty) {
      return const Center(
        child: Text("Belum ada produk.", style: TextStyle(color: MarketColors.muted)),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final p = products[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: ProductImage(url: Api.imageUrl(p.imageUrl), name: p.name, fontSize: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text("${rupiah(p.price)} / ${p.unit}", style: const TextStyle(color: MarketColors.brandSoft)),
                        Text(
                          p.stock > 0 ? "Stok ${p.stock}" : "Stok habis",
                          style: TextStyle(fontSize: 12, color: p.stock > 0 ? MarketColors.muted : MarketColors.danger),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == "view") {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ProductDetailPage(productId: p.id)),
                        );
                      }
                      if (value == "edit") _openForm(p);
                      if (value == "archive") _toggleArchive(p);
                      if (value == "delete") _delete(p);
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: "view", child: Text("Lihat")),
                      const PopupMenuItem(value: "edit", child: Text("Edit")),
                      PopupMenuItem(value: "archive", child: Text(p.isActive ? "Arsipkan" : "Tampilkan lagi")),
                      if (!p.isActive) const PopupMenuItem(value: "delete", child: Text("Hapus permanen")),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
