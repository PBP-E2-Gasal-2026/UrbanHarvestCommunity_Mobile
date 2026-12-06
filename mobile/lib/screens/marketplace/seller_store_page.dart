import "dart:async";

import "package:material_ui/material_ui.dart";

import "../../models/product.dart";
import "../../utils/api.dart";
import "../../widgets/market_theme.dart";
import "sales_page.dart";
import "my_products_page.dart";
import "../../widgets/product_card.dart";
import "product_detail_page.dart";

class SellerStorePage extends StatefulWidget {
  final String username;

  const SellerStorePage({super.key, required this.username});

  @override
  State<SellerStorePage> createState() => _SellerStorePageState();
}

class _SellerStorePageState extends State<SellerStorePage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  Map<String, dynamic>? _data;
  List<Product> _products = [];
  String _category = "";
  String _sort = "popular";
  int _page = 1;
  int _numPages = 1;
  bool _loadingMore = false;
  String? _error;
  bool _isMe = false;

  final Map<String, String> _sortOptions = {
    "popular": "Terlaris",
    "newest": "Terbaru",
    "price_asc": "Harga terendah",
    "price_desc": "Harga tertinggi",
  };

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels > _scrollController.position.maxScrollExtent - 400) {
        _loadMore();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _query(int page) {
    final query = <String, dynamic>{"sort": _sort, "page": page};
    if (_searchController.text.trim().isNotEmpty) query["q"] = _searchController.text.trim();
    if (_category.isNotEmpty) query["category"] = _category;
    return query;
  }

  Future<void> _load() async {
    try {
      final data = await Api.get("/marketplace/api/sellers/${widget.username}/", _query(1));
      final me = await Api.getUsername();
      setState(() {
        _data = data;
        _isMe = me == widget.username;
        _products = (data["results"] as List).map((e) => Product.fromJson(e)).toList();
        _page = data["page"];
        _numPages = data["num_pages"];
        _error = null;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _page >= _numPages) return;
    setState(() => _loadingMore = true);
    try {
      final data = await Api.get("/marketplace/api/sellers/${widget.username}/", _query(_page + 1));
      setState(() {
        _products.addAll((data["results"] as List).map((e) => Product.fromJson(e)));
        _page = data["page"];
        _numPages = data["num_pages"];
      });
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(flexibleSpace: const GlassBlur(), title: const Text("Toko")),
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

    final categories = _data!["categories"] as List;

    return CustomScrollView(
      controller: _scrollController,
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
                          Text("@${_data!["seller"]}", style: const TextStyle(color: MarketColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_isMe) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () =>
                              Navigator.push(context, MaterialPageRoute(builder: (context) => const MyProductsPage())),
                          child: const Text("Kelola produk"),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.push(context, MaterialPageRoute(builder: (context) => const SalesPage())),
                          child: const Text("Pesanan masuk"),
                        ),
                      ),
                    ],
                  ),
                ],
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
                    _stat("${_data!["available_count"]}", "Tersedia"),
                    _stat("${_data!["sold_total"]}", "Terjual"),
                    _stat(rating == null ? "-" : (rating as num).toStringAsFixed(1), "Rating"),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 400), _load);
                  },
                  decoration: InputDecoration(
                    hintText: "Cari di toko ini",
                    prefixIcon: const Icon(Icons.search, color: MarketColors.muted),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [_chip("Semua", ""), ...categories.map((c) => _chip(c["name"], c["slug"]))],
                  ),
                ),
                Row(
                  children: [
                    Text("${_data!["count"]} produk", style: const TextStyle(color: MarketColors.muted)),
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
          ),
        ),
        if (_products.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text("Produk tidak ditemukan.", style: TextStyle(color: MarketColors.muted)),
            ),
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
                    MaterialPageRoute(builder: (context) => ProductDetailPage(productId: _products[index].id)),
                  ),
                ),
                childCount: _products.length,
              ),
            ),
          ),
        if (_loadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }

  Widget _chip(String label, String slug) {
    final selected = _category == slug;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        labelStyle: TextStyle(color: selected ? MarketColors.surface : Colors.white),
        onSelected: (_) {
          setState(() => _category = slug);
          _load();
        },
      ),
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
