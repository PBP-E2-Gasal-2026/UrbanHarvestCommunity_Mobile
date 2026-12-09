import "dart:async";

import "package:flutter_map/flutter_map.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";

import "../models/product.dart";
import "../utils/api.dart";
import "../utils/app_tabs.dart";
import "../utils/format.dart";
import "../widgets/market_map.dart";
import "../widgets/market_theme.dart";
import "../widgets/product_card.dart";
import "marketplace/cart_page.dart";
import "marketplace/my_products_page.dart";
import "marketplace/orders_page.dart";
import "marketplace/product_detail_page.dart";
import "marketplace/sales_page.dart";

const priceRanges = {
  "under-10k": "Di bawah Rp10.000",
  "10k-25k": "Rp10.000 – Rp25.000",
  "25k-50k": "Rp25.000 – Rp50.000",
  "over-50k": "Di atas Rp50.000",
};

class CatalogFilter {
  String priceRange = "";
  String minPrice = "";
  String maxPrice = "";
  String location = "";
  bool inStock = false;

  CatalogFilter copy() => CatalogFilter()
    ..priceRange = priceRange
    ..minPrice = minPrice
    ..maxPrice = maxPrice
    ..location = location
    ..inStock = inStock;

  int get count {
    int total = 0;
    if (priceRange.isNotEmpty || minPrice.isNotEmpty || maxPrice.isNotEmpty) total++;
    if (location.isNotEmpty) total++;
    if (inStock) total++;
    return total;
  }
}

class CategorySection {
  final Category category;
  final List<Product> products;

  CategorySection(this.category, this.products);
}

class Marketplace extends StatefulWidget {
  const Marketplace({super.key});

  @override
  State<Marketplace> createState() => _MarketplaceState();
}

class _MarketplaceState extends State<Marketplace> with TabRefresh {
  @override
  final AppTab tab = AppTab.market;
  @override
  final refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();
  @override
  ScrollController get tabScrollController => _scrollController;

  @override
  Future<void> refreshSilently() async {
    // Jangan ganti daftar saat pengguna sudah memuat halaman berikutnya.
    if (!_showSections && _page > 1) return;
    await _load(silent: true);
  }

  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  List<Product> _products = [];
  List<Category> _categories = [];
  List<CategorySection> _sections = [];
  CatalogFilter _filter = CatalogFilter();
  int _allCount = 0;
  int _count = 0;
  int _page = 1;
  int _numPages = 1;
  String _category = "";
  String _sort = "newest";
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  final Map<String, String> _sortOptions = {
    "relevance": "Paling relevan",
    "newest": "Terbaru",
    "price_asc": "Harga terendah",
    "price_desc": "Harga tertinggi",
  };

  bool _mapView = false;
  Product? _selected;

  bool get _showSections =>
      !_mapView && _searchController.text.trim().isEmpty && _category.isEmpty && _filter.count == 0;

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

  Map<String, dynamic> _query() {
    final query = <String, dynamic>{"limit": _mapView ? 50 : 20};
    final keyword = _searchController.text.trim();
    String sort = _sort;
    if (keyword.isNotEmpty) {
      query["q"] = keyword;
    } else if (sort == "relevance") {
      sort = "newest";
    }
    query["sort"] = sort;
    if (_category.isNotEmpty) query["category"] = _category;
    if (_filter.priceRange.isNotEmpty) query["price_range"] = _filter.priceRange;
    if (_filter.minPrice.isNotEmpty) query["min_price"] = _filter.minPrice;
    if (_filter.maxPrice.isNotEmpty) query["max_price"] = _filter.maxPrice;
    if (_filter.location.isNotEmpty) query["location"] = _filter.location;
    if (_filter.inStock) query["in_stock"] = "true";
    return query;
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final query = _query();
      final facetQuery = Map<String, dynamic>.from(query)..remove("category");
      final facets = await Api.get("/marketplace/api/facets/", facetQuery);
      final categories = (facets["categories"] as List).map((e) => Category.fromJson(e)).toList();

      if (_showSections) {
        final filled = categories.where((c) => c.count > 0).toList();
        final results = await Future.wait(
          filled.map((c) => Api.get("/marketplace/api/search/", {"category": c.slug, "limit": 6})),
        );
        final sections = <CategorySection>[];
        for (int i = 0; i < filled.length; i++) {
          final products = (results[i]["results"] as List).map((e) => Product.fromJson(e)).toList();
          sections.add(CategorySection(filled[i], products));
        }
        setState(() => _sections = sections);
      } else {
        final data = await Api.get("/marketplace/api/search/", query);
        setState(() {
          _products = (data["results"] as List).map((e) => Product.fromJson(e)).toList();
          _count = data["count"];
          _page = 1;
          _numPages = data["num_pages"] ?? 1;
        });
      }
      setState(() {
        _categories = categories;
        _allCount = facets["all_count"];
      });
    } catch (e) {
      // Refresh diam-diam yang gagal tetap menampilkan data lama.
      if (!mounted) return;
      if (silent) {
        showMessage(context, "Marketplace belum bisa diperbarui. Coba lagi nanti.", error: true);
      } else {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_showSections || _loading || _loadingMore || _page >= _numPages) return;
    setState(() => _loadingMore = true);
    try {
      final query = _query()..["page"] = _page + 1;
      final data = await Api.get("/marketplace/api/search/", query);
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

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (value.trim().isNotEmpty && _sort == "newest") _sort = "relevance";
      if (value.trim().isEmpty && _sort == "relevance") _sort = "newest";
      _load();
    });
  }

  void _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => page));
    _load();
  }

  Future<void> _openFilter() async {
    final result = await showModalBottomSheet<CatalogFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xF2171717),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => Theme(
        data: marketTheme,
        child: FilterSheet(filter: _filter.copy()),
      ),
    );
    if (result != null) {
      setState(() => _filter = result);
      _load();
    }
  }

  void _clearAll() {
    setState(() {
      _filter = CatalogFilter();
      _category = "";
      _searchController.clear();
      _sort = "newest";
    });
    _load();
  }

  List<Map<String, dynamic>> _activeFilters() {
    final chips = <Map<String, dynamic>>[];
    final keyword = _searchController.text.trim();
    if (keyword.isNotEmpty) {
      chips.add({"label": "\"$keyword\"", "remove": () => _searchController.clear()});
    }
    if (_category.isNotEmpty) {
      final name = _categories.where((c) => c.slug == _category).map((c) => c.name).firstOrNull ?? _category;
      chips.add({"label": name, "remove": () => _category = ""});
    }
    if (_filter.priceRange.isNotEmpty) {
      chips.add({"label": priceRanges[_filter.priceRange], "remove": () => _filter.priceRange = ""});
    } else if (_filter.minPrice.isNotEmpty || _filter.maxPrice.isNotEmpty) {
      final min = _filter.minPrice.isEmpty ? "Rp0" : rupiah(int.parse(_filter.minPrice));
      final max = _filter.maxPrice.isEmpty ? "∞" : rupiah(int.parse(_filter.maxPrice));
      chips.add({
        "label": "$min – $max",
        "remove": () {
          _filter.minPrice = "";
          _filter.maxPrice = "";
        },
      });
    }
    if (_filter.location.isNotEmpty) {
      chips.add({"label": "Lokasi: ${_filter.location}", "remove": () => _filter.location = ""});
    }
    if (_filter.inStock) {
      chips.add({"label": "Stok tersedia", "remove": () => _filter.inStock = false});
    }
    return chips;
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const GlassBlur(),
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
        body: RefreshIndicator(
          key: refreshIndicatorKey,
          // Produk lama tetap tampil selama dimuat ulang.
          onRefresh: () => _load(silent: true),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header()),
              ..._content(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final chips = _activeFilters();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text("Hasil kebun segar dari tetanggamu", style: TextStyle(color: MarketColors.muted)),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: Colors.white,
                  selectedForegroundColor: MarketColors.surface,
                  foregroundColor: MarketColors.muted,
                  visualDensity: VisualDensity.compact,
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text("Daftar")),
                  ButtonSegment(value: true, label: Text("Peta")),
                ],
                selected: {_mapView},
                onSelectionChanged: (value) {
                  setState(() {
                    _mapView = value.first;
                    _selected = null;
                  });
                  _load();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearch,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: "Cari sayur, buah, bibit...",
                    prefixIcon: const Icon(Icons.search, color: MarketColors.muted),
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
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _openFilter,
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
                child: Text(_filter.count == 0 ? "Filter" : "Filter · ${_filter.count}"),
              ),
            ],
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
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...chips.map(
                  (chip) => InputChip(
                    label: Text(chip["label"], style: const TextStyle(color: MarketColors.brandSoft)),
                    backgroundColor: MarketColors.brand.withValues(alpha: 0.2),
                    side: BorderSide.none,
                    deleteIconColor: MarketColors.brandSoft,
                    onDeleted: () {
                      setState(chip["remove"]);
                      _load();
                    },
                  ),
                ),
                TextButton(onPressed: _clearAll, child: const Text("Hapus semua")),
              ],
            ),
          ],
          if (!_showSections && !_loading) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Text("$_count produk", style: const TextStyle(color: MarketColors.muted)),
                const Spacer(),
                DropdownButton<String>(
                  value: _searchController.text.trim().isEmpty && _sort == "relevance" ? "newest" : _sort,
                  underline: const SizedBox(),
                  dropdownColor: MarketColors.surface2,
                  items: _sortOptions.entries
                      .where((e) => e.key != "relevance" || _searchController.text.trim().isNotEmpty)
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

  Widget _message(String text, {bool retry = false}) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: MarketColors.muted),
              ),
              if (retry) ...[
                const SizedBox(height: 12),
                OutlinedButton(onPressed: _load, child: const Text("Coba lagi")),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content() {
    if (_loading) {
      return [const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))];
    }
    if (_error != null) return [_message(_error!, retry: true)];
    if (_showSections) {
      if (_sections.isEmpty) return [_message("Belum ada produk.")];
      return _sections.map((section) => SliverToBoxAdapter(child: _sectionRow(section))).toList();
    }
    if (_mapView) return [SliverToBoxAdapter(child: _map())];
    if (_products.isEmpty) return [_message("Produk tidak ditemukan.")];
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 4 / 5.5,
          ),
          delegate: SliverChildBuilderDelegate((context, index) {
            final product = _products[index];
            return ProductCard(
              product: product,
              onTap: () => _open(ProductDetailPage(productId: product.id)),
            );
          }, childCount: _products.length),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Center(
            child: _loadingMore
                ? const CircularProgressIndicator()
                : Text(
                    _page < _numPages ? "Geser untuk memuat lagi" : "Semua produk sudah ditampilkan",
                    style: const TextStyle(color: MarketColors.muted, fontSize: 12),
                  ),
          ),
        ),
      ),
    ];
  }

  Widget _map() {
    final points = _products.where((p) => p.latitude != null && p.longitude != null).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${points.length} produk di peta", style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 440,
              child: FlutterMap(
                options: MapOptions(
                  initialCameraFit: points.length > 1
                      ? CameraFit.coordinates(
                          coordinates: points.map((p) => LatLng(p.latitude!, p.longitude!)).toList(),
                          padding: const EdgeInsets.all(48),
                        )
                      : null,
                  initialCenter: points.length == 1 ? LatLng(points[0].latitude!, points[0].longitude!) : defaultCenter,
                  initialZoom: 12,
                  onTap: (_, _) => setState(() => _selected = null),
                ),
                children: [
                  osmTiles(),
                  MarkerLayer(
                    markers: points
                        .map(
                          (p) => pinAt(
                            LatLng(p.latitude!, p.longitude!),
                            active: p.isAvailable,
                            onTap: () => setState(() => _selected = p),
                          ),
                        )
                        .toList(),
                  ),
                  mapAttribution(),
                ],
              ),
            ),
          ),
          if (_selected != null) ...[
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.all(10),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: ProductImage(url: Api.imageUrl(_selected!.imageUrl), name: _selected!.name, fontSize: 22),
                  ),
                ),
                title: Text(_selected!.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  "${rupiah(_selected!.price)} / ${_selected!.unit}\n${_selected!.merchant} · ${_selected!.location}${_selected!.isAvailable ? "" : " · Habis"}",
                  style: const TextStyle(color: MarketColors.muted),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(ProductDetailPage(productId: _selected!.id)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionRow(CategorySection section) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              children: [
                Text(section.category.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    setState(() => _category = section.category.slug);
                    _load();
                  },
                  child: Text(
                    "Lihat semua (${section.category.count})",
                    style: const TextStyle(color: MarketColors.muted),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 230,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: section.products.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final product = section.products[index];
                return SizedBox(
                  width: 165,
                  child: ProductCard(
                    product: product,
                    onTap: () => _open(ProductDetailPage(productId: product.id)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class FilterSheet extends StatefulWidget {
  final CatalogFilter filter;

  const FilterSheet({super.key, required this.filter});

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late CatalogFilter _filter;
  late TextEditingController _min;
  late TextEditingController _max;
  late TextEditingController _location;

  @override
  void initState() {
    super.initState();
    _filter = widget.filter;
    _min = TextEditingController(text: _filter.minPrice);
    _max = TextEditingController(text: _filter.maxPrice);
    _location = TextEditingController(text: _filter.location);
  }

  void _apply() {
    _filter.minPrice = int.tryParse(_min.text.trim())?.toString() ?? "";
    _filter.maxPrice = int.tryParse(_max.text.trim())?.toString() ?? "";
    if (_filter.minPrice.isNotEmpty || _filter.maxPrice.isNotEmpty) _filter.priceRange = "";
    _filter.location = _location.text.trim();
    Navigator.pop(context, _filter);
  }

  Widget _rangeOption(String value, String label) {
    final selected = _filter.priceRange == value && _min.text.isEmpty && _max.text.isEmpty;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? MarketColors.brandSoft : MarketColors.muted,
      ),
      title: Text(label),
      onTap: () => setState(() {
        _filter.priceRange = value;
        _min.clear();
        _max.clear();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text("Filter", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton(onPressed: () => Navigator.pop(context, CatalogFilter()), child: const Text("Reset")),
                ],
              ),
              const SizedBox(height: 8),
              const Text("Harga", style: TextStyle(fontWeight: FontWeight.w600)),
              _rangeOption("", "Semua harga"),
              ...priceRanges.entries.map((e) => _rangeOption(e.key, e.value)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _min,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() => _filter.priceRange = ""),
                      decoration: const InputDecoration(hintText: "Min"),
                    ),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text("–")),
                  Expanded(
                    child: TextField(
                      controller: _max,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() => _filter.priceRange = ""),
                      decoration: const InputDecoration(hintText: "Max"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text("Lokasi", style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _location,
                decoration: const InputDecoration(hintText: "Contoh: Depok"),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Hanya stok tersedia"),
                value: _filter.inStock,
                activeThumbColor: MarketColors.brandSoft,
                onChanged: (value) => setState(() => _filter.inStock = value),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(onPressed: _apply, child: const Text("Tampilkan produk")),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
