import "package:material_ui/material_ui.dart";
import "../../models/order.dart";
import "../../utils/api.dart";
import "../../utils/format.dart";
import "../../widgets/market_theme.dart";
import "product_detail_page.dart";

const statusTabs = {
  "": "Semua",
  "pending": "Menunggu",
  "confirmed": "Disiapkan",
  "ready": "Siap diambil",
  "completed": "Selesai",
  "cancelled": "Dibatalkan",
};

const actionLabels = {
  "confirm": "Konfirmasi",
  "ready": "Siap diambil",
  "complete": "Selesai",
  "receive": "Pesanan diterima",
  "cancel": "Batalkan",
};

Color statusColor(String status) {
  switch (status) {
    case "pending":
      return Colors.amber;
    case "confirmed":
      return Colors.lightBlueAccent;
    case "ready":
      return MarketColors.brandSoft;
    case "completed":
      return MarketColors.brand;
    default:
      return MarketColors.danger;
  }
}

class StatusBadge extends StatelessWidget {
  final String status;
  final String label;

  const StatusBadge({super.key, required this.status, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class OrdersPage extends StatefulWidget {
  final bool sales;

  const OrdersPage({super.key, this.sales = false});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  List<Order> _orders = [];
  Map<String, dynamic> _counts = {};
  String _status = "";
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
      final path = widget.sales ? "/marketplace/api/sales/" : "/marketplace/api/orders/";
      final data = await Api.get(path, _status.isEmpty ? null : {"status": _status});
      setState(() {
        _orders = (data["orders"] as List).map((e) => Order.fromJson(e)).toList();
        _counts = data["counts"];
        _error = null;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.sales ? "Penjualan" : "Pesanan Saya")),
        body: Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                children: statusTabs.entries.map((tab) {
                  final selected = _status == tab.key;
                  final count = tab.key.isEmpty ? null : _counts[tab.key];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(count == null ? tab.value : "${tab.value} ($count)"),
                      selected: selected,
                      showCheckmark: false,
                      labelStyle: TextStyle(color: selected ? MarketColors.surface : Colors.white),
                      onSelected: (_) {
                        setState(() => _status = tab.key);
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(child: _list()),
          ],
        ),
      ),
    );
  }

  Widget _list() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Text(_error!, textAlign: TextAlign.center));
    if (_orders.isEmpty) {
      return const Center(child: Text("Belum ada pesanan.", style: TextStyle(color: MarketColors.muted)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _orders.length,
        itemBuilder: (context, index) {
          final order = _orders[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => OrderDetailPage(orderId: order.id)),
                );
                _load();
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text("Pesanan #${order.id}", style: const TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        StatusBadge(status: order.status, label: order.statusLabel),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${widget.sales ? "Pembeli: ${order.buyer}" : "Penjual: ${order.seller ?? "-"}"} · ${tanggal(order.createdAt)}",
                      style: const TextStyle(color: MarketColors.muted, fontSize: 12),
                    ),
                    const Divider(height: 20),
                    ...order.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text("${item.quantity}x ${item.productName}"),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Total ${rupiah(order.total)}",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: MarketColors.brandSoft),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class OrderDetailPage extends StatefulWidget {
  final int orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  Order? _order;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.get("/marketplace/api/orders/${widget.orderId}/");
      setState(() => _order = Order.fromJson(data));
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _action(String action) async {
    String reason = "";
    if (action == "cancel") {
      final result = await _askText("Batalkan pesanan", "Alasan pembatalan");
      if (result == null) return;
      reason = result;
    }
    setState(() => _busy = true);
    try {
      final data = await Api.post("/marketplace/api/orders/${widget.orderId}/$action/", {"reason": reason});
      setState(() => _order = Order.fromJson(data));
      if (mounted) showMessage(context, "Status pesanan diperbarui.");
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askText(String title, String hint) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => Theme(
        data: marketTheme,
        child: AlertDialog(
          backgroundColor: MarketColors.surface2,
          title: Text(title),
          content: TextField(
            controller: controller,
            maxLength: 200,
            decoration: InputDecoration(hintText: hint),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Kembali")),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text("Kirim"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _review(OrderItem item) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (context) => ReviewDialog(item: item),
    );
    if (sent == true) {
      _load();
      if (mounted) showMessage(context, "Terima kasih atas ulasanmu!");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: Scaffold(
        appBar: AppBar(title: Text("Pesanan #${widget.orderId}")),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    if (_error != null) return Center(child: Text(_error!, textAlign: TextAlign.center));
    if (_order == null) return const Center(child: CircularProgressIndicator());
    final order = _order!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            StatusBadge(status: order.status, label: order.statusLabel),
            const Spacer(),
            Text(tanggal(order.createdAt), style: const TextStyle(color: MarketColors.muted)),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Pembeli: ${order.buyer}"),
                Text("Penjual: ${order.seller ?? "-"}"),
                if (order.note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text("Catatan: ${order.note}", style: const TextStyle(color: MarketColors.body)),
                ],
                if (order.cancelReason.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    "Alasan batal: ${order.cancelReason}",
                    style: const TextStyle(color: MarketColors.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text("Barang", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...order.items.map(
          (item) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text(rupiah(item.subtotal)),
                    ],
                  ),
                  Text(
                    "${item.quantity} x ${rupiah(item.price)}",
                    style: const TextStyle(color: MarketColors.muted),
                  ),
                  Text(
                    "Ambil di: ${item.pickupLocation}",
                    style: const TextStyle(color: MarketColors.muted, fontSize: 12),
                  ),
                  if (item.reviewRating != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        StarRow(rating: item.reviewRating!),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.reviewComment,
                            style: const TextStyle(color: MarketColors.muted, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (item.canReview)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _review(item),
                        icon: const Icon(Icons.star_outline, color: Colors.amber),
                        label: const Text("Beri ulasan"),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text("Total", style: TextStyle(fontSize: 16)),
            const Spacer(),
            Text(
              rupiah(order.total),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: MarketColors.brandSoft),
            ),
          ],
        ),
        const SizedBox(height: 24),
        ...order.actions.map(
          (action) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: action == "cancel"
                ? OutlinedButton(
                    onPressed: _busy ? null : () => _action(action),
                    style: OutlinedButton.styleFrom(foregroundColor: MarketColors.danger),
                    child: Text(actionLabels[action] ?? action),
                  )
                : ElevatedButton(
                    onPressed: _busy ? null : () => _action(action),
                    child: Text(actionLabels[action] ?? action),
                  ),
          ),
        ),
      ],
    );
  }
}

class ReviewDialog extends StatefulWidget {
  final OrderItem item;

  const ReviewDialog({super.key, required this.item});

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  final _commentController = TextEditingController();
  int _rating = 5;
  bool _sending = false;

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      await Api.post("/marketplace/api/reviews/${widget.item.id}/", {
        "rating": _rating,
        "comment": _commentController.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: marketTheme,
      child: AlertDialog(
        backgroundColor: MarketColors.surface2,
        title: Text("Ulas ${widget.item.productName}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (i) => IconButton(
                  icon: Icon(
                    i < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: Colors.amber,
                    size: 32,
                  ),
                  onPressed: () => setState(() => _rating = i + 1),
                ),
              ),
            ),
            TextField(
              controller: _commentController,
              maxLines: 3,
              decoration: const InputDecoration(hintText: "Ceritakan pengalamanmu (opsional)"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          ElevatedButton(onPressed: _sending ? null : _send, child: const Text("Kirim")),
        ],
      ),
    );
  }
}
