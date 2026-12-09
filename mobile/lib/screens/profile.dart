import "package:material_ui/material_ui.dart";

import "../models/product.dart";
import "../models/user_profile.dart";
import "../utils/api.dart";
import "../utils/app_tabs.dart";
import "../widgets/product_card.dart";
import "../widgets/market_theme.dart";
import "community/post_detail_page.dart";
import "marketplace/product_detail_page.dart";
import "marketplace/seller_store_page.dart";
import "merchant_edit.dart";
import "profile_edit.dart";
import "seller_apply.dart";
import "seller_applications.dart";

// keluar dari akun
Future<void> logout(BuildContext context) async {
  try {
    await Api.post("/auth/api/logout/");
  } catch (e) {
    // Apabila token sudah tidak berlaku di server
  }
  await Api.clearToken();

  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text("Kamu sudah keluar.")));

  // Tab Profil otomatis kembali ke form masuk lewat Api.authChanges.
  Navigator.popUntil(context, (route) => route.isFirst);
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with TabRefresh {
  @override
  final AppTab tab = AppTab.profile;
  @override
  final refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();
  @override
  final ScrollController tabScrollController = ScrollController();

  @override
  Future<void> refreshSilently() async {
    try {
      final profile = await _fetchProfile();
      if (mounted) setState(() => _profileFuture = Future.value(profile));
    } catch (_) {
      // Data lama tetap tampil; tarik untuk refresh akan menampilkan errornya.
    }
  }

  @override
  void dispose() {
    tabScrollController.dispose();
    super.dispose();
  }

  
  late Future<UserProfile> _profileFuture;
  
  bool _isAdmin = false;
  
  List<ProfilePost> _posts = [];
  List<Product> _products = [];
  int _productCount = 0;
  String _tab = "posts"; 

  @override
  void initState() {
    super.initState();
    _profileFuture = _fetchProfile();
  }

  Future<UserProfile> _fetchProfile() async {
    
    final response = await Api.get("/auth/api/profile/");
    final profile = UserProfile.fromJson(response);

    try {
      await Api.get("/auth/api/seller/applications/");
      _isAdmin = true;
    } catch (e) {
      _isAdmin = false;
    }

    try {
      final postData = await Api.get("/forum/api/posts/", {
        "creator": profile.username,
      });
      _posts = (postData["results"] as List)
          .map((item) => ProfilePost.fromJson(item))
          .toList();
    } catch (e) {
      _posts = [];
    }

    _products = [];
    _productCount = 0;
    if (profile.isSeller) {
      try {
        final storeData = await Api.get(
          "/marketplace/api/sellers/${profile.username}/",
        );
        _productCount = storeData["product_count"] ?? 0;
        _products = (storeData["results"] as List)
            .map((item) => Product.fromJson(item))
            .toList();
      } catch (e) {
        _products = [];
      }
    }
    return profile;
  }

  Future<void> _refresh() async {
    setState(() {
      _profileFuture = _fetchProfile();
    });
    await _profileFuture;
  }

  // Tab Profil menampilkan form masuk begitu token dihapus.
  Future<void> _goToLogin() => Api.clearToken();

  Future<void> _goToEdit(UserProfile profile) async {
    
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileEditPage(profile: profile),
      ),
    );
    if (saved == true) _refresh();
  }

  Future<void> _goToSellerApply(UserProfile profile) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SellerApplyPage(isSeller: profile.isSeller),
      ),
    );
    _refresh(); 
  }

  Future<void> _goToMerchantEdit(UserProfile profile) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => MerchantEditPage(merchant: profile.merchant),
      ),
    );
    if (saved == true) _refresh();
  }

  void _goToStore(UserProfile profile) {
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SellerStorePage(username: profile.username),
      ),
    );
  }

  void _goToApplications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SellerApplicationsPage()),
    );
  }

  // Tombol Keluar ada di AppBar, jadi minta konfirmasi supaya tidak tersentuh tanpa sengaja.
  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: MarketColors.danger),
        title: const Text("Keluar dari akun?"),
        content: const Text("Kamu perlu masuk lagi untuk memakai keranjang, forum, dan AI\u00A0Search."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: MarketColors.danger),
            child: const Text("Keluar"),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await logout(context);
  }

  @override
  Widget build(BuildContext context) {
    
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Profil Saya"),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _confirmLogout,
                style: TextButton.styleFrom(foregroundColor: MarketColors.danger),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text("Keluar"),
              ),
            ),
          ],
        ),
        body: FutureBuilder<UserProfile>(
          future: _profileFuture,
          builder: (context, snapshot) {
            
            // Spinner hanya saat pertama memuat; saat refresh, data lama tetap tampil.
            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            
            if (snapshot.hasError) {
              final error = snapshot.error;
              
              if (error is ApiException && error.status == 401) {
                return _message(
                  "Sesi kamu sudah habis. Silakan masuk lagi.",
                  "Masuk",
                  _goToLogin,
                );
              }
              return _message(
                "Gagal memuat profil: $error",
                "Coba lagi",
                _refresh,
              );
            }

            final profile = snapshot.data!;
            return RefreshIndicator(
              key: refreshIndicatorKey,
              onRefresh: _refresh,
              child: ListView(
                controller: tabScrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  _header(profile),
                  const SizedBox(height: 12),
                  Text(
                    profile.username,
                    style: const TextStyle(
                      fontFamily: "PlayfairDisplay",
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _badge(profile.isSeller ? "Petani - Penjual" : "Petani"),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    profile.bio.isEmpty
                        ? "Kamu belum menulis bio. Ceritakan sedikit tentang kebunmu lewat Edit profil."
                        : profile.bio,
                    style: const TextStyle(
                      color: MarketColors.muted,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (profile.location.isNotEmpty)
                    _infoRow(Icons.place_outlined, profile.location),
                  if (profile.community.isNotEmpty)
                    _infoRow(Icons.groups_outlined, profile.community),
                  const SizedBox(height: 24),
                  
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (profile.isSeller)
                        ElevatedButton(
                          onPressed: () => _goToStore(profile),
                          child: const Text("Lihat toko"),
                        ),
                      OutlinedButton(
                        onPressed: () => _goToEdit(profile),
                        child: const Text("Edit profil"),
                      ),
                      if (profile.isSeller)
                        OutlinedButton(
                          onPressed: () => _goToMerchantEdit(profile),
                          child: Text(
                            profile.merchant == null
                                ? "Buat merchant"
                                : "Edit merchant",
                          ),
                        ),
                      if (!profile.isSeller && !_isAdmin)
                        ElevatedButton(
                          onPressed: () => _goToSellerApply(profile),
                          child: const Text("Ajukan jadi penjual"),
                        ),
                      if (_isAdmin)
                        ElevatedButton(
                          onPressed: _goToApplications,
                          child: const Text("Antrean pengajuan"),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  Row(
                    children: [
                      _stat(_posts.length, "Postingan"),
                      if (profile.isSeller) ...[
                        const SizedBox(width: 32),
                        _stat(_productCount, "Produk"),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _tabButton("posts", "Postingan"),
                      if (profile.isSeller) _tabButton("produk", "Produk"),
                    ],
                  ),
                  const Divider(height: 1),
                  if (_tab == "produk" && profile.isSeller)
                    _productTab(profile)
                  else
                    _postTab(),
                  // Penjual yang belum punya merchant
                  if (profile.isSeller && profile.merchant == null) ...[
                    const SizedBox(height: 24),
                    _createMerchantCard(profile),
                  ],
                  // Penjual yang sudah punya merchant
                  if (profile.merchant != null) ...[
                    const SizedBox(height: 24),
                    _merchantCard(profile),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _stat(int value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$value",
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        Text(label, style: const TextStyle(color: MarketColors.muted)),
      ],
    );
  }

  
  Widget _tabButton(String value, String label) {
    final selected = _tab == value;
    return InkWell(
      onTap: () => setState(() => _tab = value),
      child: Container(
        margin: const EdgeInsets.only(right: 24),
        padding: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? Colors.white : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : MarketColors.muted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _postTab() {
    if (_posts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Text(
              "Kamu belum menulis postingan.",
              style: TextStyle(color: MarketColors.muted),
            ),
            TextButton(
              onPressed: () => AppTabs.go(context, AppTab.forum),
              child: const Text("Mulai di forum"),
            ),
          ],
        ),
      );
    }
    final shown = _posts.take(10).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      // Kartu berjajar ke samping lalu turun: 2 kolom di HP, lebih banyak di layar lebar.
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: shown.length,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisExtent: 168,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemBuilder: (context, index) => _ProfilePostCard(
          post: shown[index],
          onTap: () => _openPost(shown[index]),
        ),
      ),
    );
  }

  Future<void> _openPost(ProfilePost post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PostDetailPage(postId: post.id)),
    );
    // Like, komentar, atau suntingan di detail ikut diperbarui.
    if (mounted) _refresh();
  }

  Widget _productTab(UserProfile profile) {
    if (_products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            "Belum ada produk aktif.",
            style: TextStyle(color: MarketColors.muted),
          ),
        ),
      );
    }
    final shown = _products.take(9).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: shown.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 4 / 5.5,
          ),
          itemBuilder: (context, index) => ProductCard(
            product: shown[index],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    ProductDetailPage(productId: shown[index].id),
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: () => _goToStore(profile),
          child: const Text("Lihat semua produk di toko →"),
        ),
      ],
    );
  }

  
  Widget _createMerchantCard(UserProfile profile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Buat merchant-mu",
              style: TextStyle(
                fontFamily: "PlayfairDisplay",
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Beri nama toko supaya pembeli lebih mudah mengenalimu.",
              style: TextStyle(color: MarketColors.muted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _goToMerchantEdit(profile),
              child: const Text("Buat merchant"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _merchantCard(UserProfile profile) {
    final merchant = profile.merchant!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "MERCHANT",
              style: TextStyle(
                color: MarketColors.brandSoft,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              merchant.name,
              style: const TextStyle(
                fontFamily: "PlayfairDisplay",
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            if (merchant.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                merchant.description,
                style: const TextStyle(color: MarketColors.muted),
              ),
            ],
            if (merchant.location.isNotEmpty)
              _infoRow(Icons.place_outlined, merchant.location),
            if (merchant.contact.isNotEmpty)
              _infoRow(Icons.call_outlined, merchant.contact),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => _goToStore(profile),
              child: const Text("Kunjungi toko"),
            ),
          ],
        ),
      ),
    );
  }


  Widget _header(UserProfile profile) {
    return SizedBox(
      height: 190,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              "assets/images/footer.jpg",
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(left: 16, bottom: 0, child: _photo(profile)),
        ],
      ),
    );
  }

  Widget _photo(UserProfile profile) {
    final url = Api.imageUrl(profile.photo);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(
        color: MarketColors.canvas,
        shape: BoxShape.circle,
      ),
      child: CircleAvatar(
        radius: 44,
        backgroundColor: MarketColors.placeholder,
        backgroundImage: url.isEmpty ? null : NetworkImage(url),
     
        child: url.isEmpty
            ? Text(
                profile.username.isEmpty
                    ? "?"
                    : profile.username[0].toUpperCase(),
                style: const TextStyle(
                  fontFamily: "PlayfairDisplay",
                  fontSize: 40,
                  color: MarketColors.brandSoft,
                ),
              )
            : null,
      ),
    );
  }

  
  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: MarketColors.brand.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: MarketColors.brandSoft,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: MarketColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: MarketColors.body)),
          ),
        ],
      ),
    );
  }

  Widget _message(String text, String buttonText, VoidCallback onPressed) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onPressed, child: Text(buttonText)),
          ],
        ),
      ),
    );
  }
}

/// Kartu ringkas postingan di tab Postingan profil.
class _ProfilePostCard extends StatelessWidget {
  final ProfilePost post;
  final VoidCallback onTap;

  const _ProfilePostCard({required this.post, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.dateLabel,
                style: const TextStyle(color: MarketColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  post.content,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: MarketColors.body, fontSize: 14, height: 1.45),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _count(Icons.favorite_border_rounded, post.likeCount, "suka"),
                  const SizedBox(width: 14),
                  _count(Icons.chat_bubble_outline_rounded, post.commentCount, "komentar"),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _count(IconData icon, int value, String label) {
    return Semantics(
      label: "$value $label",
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(icon, size: 16, color: MarketColors.muted),
          const SizedBox(width: 4),
          Text("$value", style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}
