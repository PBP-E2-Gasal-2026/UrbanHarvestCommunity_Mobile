import "package:material_ui/material_ui.dart";

import "../../models/ai_search.dart";
import "../../widgets/market_theme.dart";
import "product_result_card.dart";
import "thinking_panel.dart";

/// Satu giliran percakapan: pertanyaan pengguna dan jawaban AI.
class ChatTurn {
  final String prompt;
  String status = AiSearchStatus.pending;
  AiSearchResult? result;
  String? error;

  ChatTurn(this.prompt);

  bool get isLoading => result == null && error == null;
  bool get isFailed => error != null || (result?.isFailed ?? false);
}

class ChatTurnView extends StatelessWidget {
  final ChatTurn turn;

  const ChatTurnView({super.key, required this.turn});

  String get _statusLabel => turn.status == AiSearchStatus.processing ? "Mencari produk yang cocok" : "Berpikir";

  @override
  Widget build(BuildContext context) {
    final answer = turn.error ?? turn.result?.explanation ?? "";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: MarketColors.surface2,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(6),
                ),
              ),
              child: Text(turn.prompt, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.45)),
            ),
          ),
        ),
        const SizedBox(height: 18),
        ThinkingPanel(
          label: _statusLabel,
          loading: turn.isLoading,
          failed: turn.isFailed,
          lines: turn.isFailed || turn.result == null
              ? const []
              : interpretFilters(turn.result!.filters, degraded: turn.result!.degraded),
        ),
        if (!turn.isLoading) ...[
          const SizedBox(height: 14),
          Text(
            answer,
            style: TextStyle(color: turn.isFailed ? MarketColors.danger : MarketColors.body, fontSize: 15, height: 1.7),
          ),
          if (turn.result?.products.isNotEmpty ?? false) ...[
            const SizedBox(height: 16),
            ProductResultStrip(products: turn.result!.products),
          ],
        ],
      ],
    );
  }
}
