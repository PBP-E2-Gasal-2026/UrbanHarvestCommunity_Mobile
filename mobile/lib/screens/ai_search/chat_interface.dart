import "package:material_ui/material_ui.dart";

import "../../utils/ai_search_api.dart";
import "../../utils/api.dart";
import "../../widgets/left_drawer.dart";
import "../../widgets/market_theme.dart";
import "../login.dart";
import "../../utils/prompt_limitation.dart";
import "../marketplace.dart";
import "chat_intro.dart";
import "chat_turn.dart";

/// Halaman AI Search berbentuk percakapan, padanan `llm_searching/search.html`.
class AiSearch extends StatefulWidget {
  const AiSearch({super.key});

  @override
  State<AiSearch> createState() => _AiSearchState();
}

class _AiSearchState extends State<AiSearch> {
  final _prompt = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatTurn> _turns = [];
  bool _submitting = false;
  bool _disposed = false;

  /// Null selama status login belum diketahui. API hanya melayani pengguna
  /// yang sudah masuk (`IsAuthenticated`), sama dengan `@login_required` di web.
  bool? _loggedIn;

  @override
  void initState() {
    super.initState();
    _prompt.addListener(() => setState(() {}));
    _checkLogin();
    Api.authChanges.addListener(_checkLogin);
  }

  Future<void> _checkLogin() async {
    final token = await Api.getToken();
    if (mounted) setState(() => _loggedIn = token != null);
  }

  Future<void> _openLogin() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
  }

  @override
  void dispose() {
    _disposed = true;
    Api.authChanges.removeListener(_checkLogin);
    _prompt.dispose();
    _scroll.dispose();
    super.dispose();
  }

  PromptLimits get _limits => PromptLimits.of(_prompt.text);

  bool get _canSend => !_submitting && !_limits.overLimit && _prompt.text.trim().isNotEmpty;

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _submit() async {
    if (!_canSend) return;
    final turn = ChatTurn(_prompt.text.trim());
    setState(() {
      _turns.add(turn);
      _submitting = true;
      _prompt.clear();
    });
    _scrollToEnd();

    try {
      final result = await AiSearchApi.search(
        turn.prompt,
        isCancelled: () => _disposed,
        onStatus: (status) {
          if (mounted) setState(() => turn.status = status);
        },
      );
      if (result == null || !mounted) return;
      setState(() => turn.result = result);
    } catch (e) {
      if (!mounted) return;
      setState(() => turn.error = AiSearchApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
      _scrollToEnd();
    }
  }

  void _askExample(String text) {
    _prompt.text = text;
    _submit();
  }

  void _openMarketplace() {
    Navigator.push(context, MaterialPageRoute(builder: (context) => const Marketplace()));
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(title: const Text("AI Search")),
        drawer: const LeftDrawer(),
        body: switch (_loggedIn) {
          null => const Center(child: CircularProgressIndicator()),
          false => EmptyState(
            icon: Icons.lock_outline_rounded,
            message: "Masuk terlebih dahulu untuk bertanya ke AI Search.",
            action: ElevatedButton(onPressed: _openLogin, child: const Text("Masuk")),
          ),
          true => _chat(),
        },
      ),
    );
  }

  Widget _chat() {
    return Column(
      children: [
        Expanded(
          child: _turns.isEmpty
              ? ChatIntro(onExample: _askExample, onOpenMarketplace: _openMarketplace)
              : ListView.separated(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  itemCount: _turns.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 36),
                  itemBuilder: (context, index) => ChatTurnView(
                    key: ObjectKey(_turns[index]),
                    turn: _turns[index],
                    onRevealed: index == _turns.length - 1 ? _scrollToEnd : null,
                  ),
                ),
        ),
        _composer(),
      ],
    );
  }

  Widget _composer() {
    final limits = _limits;
    return GlassBar(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 4, 6, 6),
        decoration: BoxDecoration(
          color: MarketColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MarketColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _prompt,
              minLines: 1,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: const InputDecoration(
                hintText: "Tanya apa saja, misalnya: tomat di Depok di bawah Rp30.000 per kg",
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      limits.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: limits.overLimit ? MarketColors.danger : Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: "Kirim pertanyaan",
                  onPressed: _canSend ? _submit : null,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: MarketColors.surface,
                    disabledBackgroundColor: Colors.white.withValues(alpha: 0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
