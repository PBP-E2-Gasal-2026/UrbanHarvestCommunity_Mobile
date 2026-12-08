import "package:material_ui/material_ui.dart";

import "../../models/post.dart";
import "../../utils/api.dart";
import "../../widgets/market_theme.dart";

class PostFormPage extends StatefulWidget {
  final Post? post;

  const PostFormPage({super.key, this.post});

  @override
  State<PostFormPage> createState() => _PostFormPageState();
}

class _PostFormPageState extends State<PostFormPage> {
  static const _maxWords = 1000;

  late final TextEditingController _controller = TextEditingController(text: widget.post?.content ?? "");
  bool _saving = false;

  bool get _editing => widget.post != null;

  int get _words => _controller.text.split(RegExp(r"\s+")).where((w) => w.isNotEmpty).length;

  bool get _valid => _words > 0 && _words <= _maxWords;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final text = _controller.text.trim();
    try {
      if (_editing) {
        await Api.patch("/forum/api/posts/${widget.post!.id}/", {"content": text});
      } else {
        await Api.post("/forum/api/posts/", {"content": text});
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final overLimit = _words > _maxWords;
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const GlassBlur(),
          title: Text(_editing ? "Edit Postingan" : "Postingan Baru"),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 8,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: "Apa yang sedang tumbuh di kebunmu?"),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                "$_words/1.000 kata",
                style: TextStyle(fontSize: 12, color: overLimit ? MarketColors.danger : MarketColors.muted),
              ),
            ),
            if (overLimit)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  "Maksimal 1.000 kata. Persingkat postinganmu.",
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: MarketColors.danger),
                ),
              ),
          ],
        ),
        bottomNavigationBar: GlassBar(
          child: ElevatedButton(
            onPressed: _valid && !_saving ? _save : null,
            child: Text(_saving ? "Menyimpan..." : (_editing ? "Simpan" : "Posting")),
          ),
        ),
      ),
    );
  }
}
