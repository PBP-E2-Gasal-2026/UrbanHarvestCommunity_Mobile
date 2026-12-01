import "dart:async";
import "package:material_ui/material_ui.dart";
import "../models/product.dart";
import "../utils/api.dart";
import "../widgets/left_drawer.dart";
import "../widgets/market_theme.dart";
import "../widgets/product_card.dart";
import "marketplace/cart_page.dart";
import "marketplace/my_products_page.dart";
import "marketplace/orders_page.dart";
import "marketplace/product_detail_page.dart";
import "marketplace/sales_page.dart";

class Marketplace extends StatefulWidget {
  const Marketplace({super.key});

  @override
  State<Marketplace> createState() => _MarketplaceState();
}

class _MarketplaceState extends State<Marketplace> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Product> _products = [];
  List<Category> _categories = [];
  int _allCount = 0;
  String _category = "";
  String _sort = "newest";
  bool _inStock = false;
  bool _loading = true;
  String? _error;

  final Map<String, String> _sortOptions = {
    "newest": "Terbaru",
    "price_asc": "Harga terendah",
    "price_desc": "Harga tertinggi",
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _query() {
    final query = <String, dynamic>{"limit": 50, "sort": _sort};
    final keyword = _searchController.text.trim();
    if (keyword.isNotEmpty) {
      query["q"] = keyword;
      if (_sort == "newest") query["sort"] = "relevance";
    }
    if (_category.isNotEmpty) query["category"] = _category;
    if (_inStock) query["in_stock"] = "true";
    return query;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = _query();
      final facetQuery = Map<String, dynamic>.from(query)..remove("category");
      final results = await Future.wait([
        Api.get("/marketplace/api/search/", query),
        Api.get("/marketplace/api/facets/", facetQuery),
      ]);
      setState(() {
        _products = (results[0]["results"] as List).map((e) => Product.fromJson(e)).toList();
        _categories = (results[1]["categories"] as List).map((e) => Category.fromJson(e)).toList();
        _allCount = results[1]["all_count"];
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Marketplace"),
          actions: [
            IconButton(
              tooltip: "Keranjang",
              icon: const Icon(Icons.shopping_bag_outlined),
              onPressed: () => _open(const CartPage()),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == "orders") _open(const OrdersPage());
                if (value == "products") _open(const MyProductsPage());
                if (value == "sales") _open(const SalesPage());
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: "orders", child: Text("Pesanan Saya")),
                PopupMenuItem(value: "products", child: Text("Produk Saya")),
                PopupMenuItem(value: "sales", child: Text("Penjualan")),
              ],
            ),
          ],
        ),
        drawer: const LeftDrawer(),
        body: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header()),
              _content(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Hasil kebun segar dari tetanggamu",
            style: TextStyle(color: MarketColors.muted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: _onSearch,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: "Cari sayur, buah, bibit...",
              prefixIcon: const Icon(Icons.search, color: MarketColors.muted),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip("Semua ($_allCount)", _category.isEmpty, () => _category = ""),
                ..._categories.map(
                  (c) => _chip("${c.name} (${c.count})", _category == c.slug, () => _category = c.slug),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              FilterChip(
                label: const Text("Stok tersedia"),
                selected: _inStock,
                showCheckmark: false,
                labelStyle: TextStyle(color: _inStock ? MarketColors.surface : Colors.white),
                onSelected: (value) {
                  setState(() => _inStock = value);
                  _load();
                },
              ),
              const Spacer(),
              DropdownButton<String>(
                value: _sort,
                underline: const SizedBox(),
                dropdownColor: MarketColors.surface2,
                items: _sortOptions.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (value) {
                  setState(() => _sort = value!);
                  _load();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        labelStyle: TextStyle(color: selected ? MarketColors.surface : Colors.white),
        onSelected: (_) {
          setState(onTap);
          _load();
        },
      ),
    );
  }

  Widget _content() {
    if (_loading) {
      return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text("Coba lagi")),
            ],
          ),
        ),
      );
    }
    if (_products.isEmpty) {
      return const SliverFillRemaining(
        child: Center(
          child: Text("Produk tidak ditemukan.", style: TextStyle(color: MarketColors.muted)),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 4 / 5.5,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final product = _products[index];
            return ProductCard(
              product: product,
              onTap: () => _open(ProductDetailPage(productId: product.id)),
            );
          },
          childCount: _products.length,
        ),
      ),
    );
  }
}
