import "package:material_ui/material_ui.dart";

import "../../models/post.dart";
import "../../utils/api.dart";
import "../../widgets/market_theme.dart";
import "../../widgets/post_card.dart";
import "../login.dart";
import "post_form_page.dart";

class PostDetailPage extends StatefulWidget {
  final String postId;

  const PostDetailPage({super.key, required this.postId});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final _commentController = TextEditingController();
  final _commentFocus = FocusNode();

  Post? _post;
  String? _username;
  String? _error;
  bool _liking = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final username = await Api.getUsername();
      final data = await Api.get("/forum/api/posts/${widget.postId}/");
      final post = Post.fromJson(data);
      if (!mounted) return;
      setState(() {
        _username = username;
        _post = post;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (_post == null) {
        setState(() => _error = e.toString());
      } else {
        showMessage(context, e.toString(), error: true);
      }
    }
  }

  Future<void> _toggleLike() async {
    final post = _post;
    if (post == null || _liking) return;
    if (_username == null) {
      showMessage(context, "Masuk untuk menyukai postingan.", error: true);
      return;
    }
    _liking = true;
    setState(() => _post = post.copyWith(liked: !post.liked, likeCount: post.likeCount + (post.liked ? -1 : 1)));
    try {
      final data = await Api.post("/forum/api/posts/${post.id}/like/");
      if (mounted) setState(() => _post = post.copyWith(liked: data["liked"], likeCount: data["count"]));
    } catch (e) {
      if (mounted) {
        setState(() => _post = post);
        showMessage(context, e.toString(), error: true);
      }
    } finally {
      _liking = false;
    }
  }

  void _focusComment() {
    if (_username == null) {
      showMessage(context, "Masuk untuk berkomentar.", error: true);
      return;
    }
    _commentFocus.requestFocus();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Api.post("/forum/api/posts/${widget.postId}/comments/", {"content": text});
      if (!mounted) return;
      _commentController.clear();
      FocusScope.of(context).unfocus();
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _editComment(Comment comment) async {
    final text = await showDialog<String>(
      context: context,
      builder: (context) => _EditCommentDialog(initial: comment.content),
    );
    if (text == null || text.isEmpty || text == comment.content) return;
    try {
      await Api.patch("/forum/api/posts/${widget.postId}/comments/${comment.id}/", {"content": text});
      if (!mounted) return;
      showMessage(context, "Komentar diperbarui.");
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _deleteComment(Comment comment) async {
    final yes = await konfirmasiHapus(
      context,
      title: "Hapus komentar?",
      message: "Komentar ini akan dihapus permanen.",
    );
    if (!yes) return;
    try {
      await Api.delete("/forum/api/posts/${widget.postId}/comments/${comment.id}/");
      if (!mounted) return;
      showMessage(context, "Komentar dihapus.");
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _editPost() async {
    final post = _post;
    if (post == null) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => PostFormPage(post: post)),
    );
    if (saved != true || !mounted) return;
    showMessage(context, "Postingan diperbarui.");
    await _load();
  }

  Future<void> _deletePost() async {
    final yes = await konfirmasiHapus(
      context,
      title: "Hapus postingan?",
      message: "Postingan ini akan dihapus permanen.",
    );
    if (!yes) return;
    try {
      await Api.delete("/forum/api/posts/${widget.postId}/");
      if (mounted) Navigator.pop(context, "deleted");
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _openLogin() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(flexibleSpace: const GlassBlur(), title: const Text("Postingan")),
        body: _body(),
        bottomNavigationBar: _post == null ? null : _commentBar(),
      ),
    );
  }

  Widget _body() {
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        action: ElevatedButton(onPressed: _load, child: const Text("Coba lagi")),
      );
    }
    final post = _post;
    if (post == null) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          PostCard(
            post: post,
            isOwner: _username == post.creator,
            expanded: true,
            onLike: _toggleLike,
            onComment: _focusComment,
            onEdit: _editPost,
            onDelete: _deletePost,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              "Komentar (${post.comments.length})",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          if (post.comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text("Belum ada komentar.", style: TextStyle(color: MarketColors.muted)),
            )
          else
            for (final comment in post.comments) _commentTile(comment),
        ],
      ),
    );
  }

  Widget _commentTile(Comment comment) {
    final isOwner = _username == comment.creator;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(name: comment.creator, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: comment.creator,
                                style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                              ),
                              TextSpan(
                                text: " · ${waktuLalu(comment.createdAt)}",
                                style: const TextStyle(fontSize: 12, color: MarketColors.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          comment.content,
                          style: const TextStyle(fontSize: 14, height: 1.45, color: MarketColors.body),
                        ),
                      ],
                    ),
                  ),
                  if (isOwner)
                    PopupMenuButton<String>(
                      tooltip: "Opsi komentar",
                      padding: EdgeInsets.zero,
                      iconSize: 20,
                      icon: const Icon(Icons.more_horiz, color: MarketColors.muted),
                      onSelected: (value) {
                        if (value == "edit") _editComment(comment);
                        if (value == "delete") _deleteComment(comment);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: "edit", child: Text("Edit")),
                        PopupMenuItem(
                          value: "delete",
                          child: Text("Hapus", style: TextStyle(color: MarketColors.danger)),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentBar() {
    if (_username == null) {
      return GlassBar(
        child: ElevatedButton(onPressed: _openLogin, child: const Text("Masuk untuk berkomentar")),
      );
    }
    return GlassBar(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              focusNode: _commentFocus,
              minLines: 1,
              maxLines: 4,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: "Tulis komentar...",
                counterText: "",
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: "Kirim komentar",
            onPressed: _sending ? null : _sendComment,
            style: IconButton.styleFrom(backgroundColor: MarketColors.brand, foregroundColor: Colors.white),
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}

class _EditCommentDialog extends StatefulWidget {
  final String initial;

  const _EditCommentDialog({required this.initial});

  @override
  State<_EditCommentDialog> createState() => _EditCommentDialogState();
}

class _EditCommentDialogState extends State<_EditCommentDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: AlertDialog(
        title: const Text("Edit komentar"),
        content: TextField(controller: _controller, autofocus: true, minLines: 2, maxLines: 6, maxLength: 1000),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, _controller.text.trim()), child: const Text("Simpan")),
        ],
      ),
    );
  }
}
