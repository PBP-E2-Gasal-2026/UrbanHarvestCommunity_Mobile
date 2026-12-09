import "package:material_ui/material_ui.dart";

import "../models/post.dart";
import "../utils/api.dart";
import "../utils/app_tabs.dart";
import "../widgets/market_theme.dart";
import "../widgets/post_card.dart";
import "community/post_detail_page.dart";
import "community/post_form_page.dart";
import "login.dart";

const _cardMargin = EdgeInsets.symmetric(horizontal: 16, vertical: 6);

class Community extends StatefulWidget {
  const Community({super.key});

  @override
  State<Community> createState() => _CommunityState();
}


class _CommunityState extends State<Community> with TabRefresh {
  @override
  final AppTab tab = AppTab.forum;
  @override
  final refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();
  @override
  final ScrollController tabScrollController = ScrollController();

  @override
  Future<void> refreshSilently() => _load(silent: true);

  final Set<String> _liking = {};

  List<Post> _posts = [];
  String _urut = "terbaru";
  String? _username;
  String? _error;
  bool _loading = true;

  bool get _loggedIn => _username != null;

  @override
  void initState() {
    super.initState();
    _load();
    Api.authChanges.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    Api.authChanges.removeListener(_onAuthChanged);
    tabScrollController.dispose();
    super.dispose();
  }

  void _onAuthChanged() => _load(silent: true);

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final username = await Api.getUsername();
      final data = await Api.get("/forum/api/posts/", {"urut": _urut});
      final posts = (data["results"] as List).map((p) => Post.fromJson(p)).toList();
      if (!mounted) return;
      setState(() {
        _username = username;
        _posts = posts;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (silent) {
        showMessage(context, "Forum belum bisa diperbarui. Coba lagi nanti.", error: true);
        return;
      }
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _changeSort(int index) {
    final urut = index == 0 ? "terbaru" : "populer";
    if (urut == _urut) return;
    setState(() => _urut = urut);
    _load();
  }

  void _replace(Post post) {
    if (!mounted) return;
    setState(() => _posts = [for (final p in _posts) p.id == post.id ? post : p]);
  }

  Future<void> _toggleLike(Post post) async {
    if (!_loggedIn) {
      showMessage(context, "Masuk untuk menyukai postingan.", error: true);
      return;
    }
    if (!_liking.add(post.id)) return;
    _replace(post.copyWith(liked: !post.liked, likeCount: post.likeCount + (post.liked ? -1 : 1)));
    try {
      final data = await Api.post("/forum/api/posts/${post.id}/like/");
      _replace(post.copyWith(liked: data["liked"], likeCount: data["count"]));
    } catch (e) {
      _replace(post);
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      _liking.remove(post.id);
    }
  }

  Future<void> _delete(Post post) async {
    final yes = await konfirmasiHapus(
      context,
      title: "Hapus postingan?",
      message: "Postingan ini akan dihapus permanen.",
    );
    if (!yes) return;
    try {
      await Api.delete("/forum/api/posts/${post.id}/");
      if (!mounted) return;
      setState(() => _posts = _posts.where((p) => p.id != post.id).toList());
      showMessage(context, "Postingan dihapus.");
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _openForm([Post? post]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => PostFormPage(post: post)),
    );
    if (saved != true || !mounted) return;
    showMessage(context, post == null ? "Postingan dibagikan." : "Postingan diperbarui.");
    _load(silent: true);
  }

  Future<void> _openDetail(Post post) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => PostDetailPage(postId: post.id)),
    );
    if (!mounted) return;
    if (result == "deleted") showMessage(context, "Postingan dihapus.");
    _load(silent: true);
  }

  Future<void> _openLogin() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
    if (mounted) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            flexibleSpace: const GlassBlur(),
            title: const Text("Forum Komunitas"),
            bottom: TabBar(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              splashBorderRadius: BorderRadius.circular(999),
              onTap: _changeSort,
              tabs: const [
                Tab(text: "Terbaru"),
                Tab(text: "Populer"),
              ],
            ),
          ),
          body: _body(),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        action: ElevatedButton(onPressed: _load, child: const Text("Coba lagi")),
      );
    }
    return RefreshIndicator(
      key: refreshIndicatorKey,
      // Postingan lama tetap tampil selama dimuat ulang.
      onRefresh: () => _load(silent: true),
      child: CustomScrollView(
        controller: tabScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _composer()),
          if (_posts.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.forum_outlined,
                message: "Belum ada postingan.\nJadilah yang pertama berbagi cerita kebunmu.",
              ),
            )
          else
            SliverList.builder(
              itemCount: _posts.length,
              itemBuilder: (context, i) {
                final post = _posts[i];
                return PostCard(
                  post: post,
                  isOwner: _username == post.creator,
                  onTap: () => _openDetail(post),
                  onLike: () => _toggleLike(post),
                  onComment: () => _openDetail(post),
                  onEdit: () => _openForm(post),
                  onDelete: () => _delete(post),
                );
              },
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _composer() {
    if (!_loggedIn) {
      return Card(
        margin: _cardMargin,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  "Masuk untuk menulis postingan, menyukai, dan berkomentar.",
                  style: TextStyle(color: MarketColors.body),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(onPressed: _openLogin, child: const Text("Masuk")),
            ],
          ),
        ),
      );
    }
    return Card(
      margin: _cardMargin,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openForm(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              UserAvatar(name: _username!),
              const SizedBox(width: 12),
              const Expanded(
                child: Text("Apa yang sedang tumbuh di kebunmu?", style: TextStyle(color: MarketColors.muted)),
              ),
              const Icon(Icons.edit_outlined, color: MarketColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}