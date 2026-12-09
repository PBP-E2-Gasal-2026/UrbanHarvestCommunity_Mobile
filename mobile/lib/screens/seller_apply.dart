import "package:material_ui/material_ui.dart";

import "../models/seller_application.dart";
import "../utils/api.dart";
import "../widgets/market_theme.dart";

// Halaman "Pengajuan menjadi Petani - Penjual"
class SellerApplyPage extends StatefulWidget {
  final bool isSeller;

  const SellerApplyPage({super.key, required this.isSeller});

  @override
  State<SellerApplyPage> createState() => _SellerApplyPageState();
}

class _SellerApplyPageState extends State<SellerApplyPage> {
  late Future<List<SellerApplication>> _applicationsFuture;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _applicationsFuture = _fetchApplications();
  }

  Future<List<SellerApplication>> _fetchApplications() async {
    final response = await Api.get("/auth/api/seller/apply/");
    return (response["applications"] as List)
        .map((item) => SellerApplication.fromJson(item))
        .toList();
  }

  Future<void> _apply() async {
    setState(() => _isSubmitting = true);
    try {
      await Api.post("/auth/api/seller/apply/");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Pengajuan berhasil dikirim.")),
      );
      setState(() {
        _applicationsFuture = _fetchApplications();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak dapat terhubung ke server.")),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(),
        body: FutureBuilder<List<SellerApplication>>(
          future: _applicationsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    "Gagal memuat pengajuan: ${snapshot.error}",
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final applications = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Pengajuan menjadi Petani - Penjual",
                          style: TextStyle(
                            fontFamily: "PlayfairDisplay",
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "Setelah pengajuanmu disetujui, kamu bisa membuat merchant "
                          "dan etalase. Kamu pun bisa mengelola produk dan stok di "
                          "marketplace.",
                          style: TextStyle(color: MarketColors.body),
                        ),
                        const SizedBox(height: 20),
                        ..._actions(applications),
                      ],
                    ),
                  ),
                ),
                if (applications.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _history(applications),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _actions(List<SellerApplication> applications) {
    final latest = applications.isEmpty ? null : applications.first;
    final backButton = OutlinedButton(
      onPressed: () => Navigator.pop(context),
      child: const Text("Kembali ke profil"),
    );

    if (widget.isSeller) {
      return [
        _notice("Kamu sudah menjadi penjual.", MarketColors.brandSoft),
        const SizedBox(height: 16),
        backButton,
      ];
    }
    if (latest != null && latest.status == "pending") {
      return [
        _notice("Pengajuanmu sedang menunggu tinjauan Admin.", _warning),
        const SizedBox(height: 16),
        backButton,
      ];
    }
    return [
      if (latest != null && latest.status == "rejected") ...[
        _notice(
          "Pengajuan terakhirmu ditolak. Apa kamu ingin mengajukan ulang?",
          MarketColors.danger,
        ),
        const SizedBox(height: 16),
      ],
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          ElevatedButton(
            onPressed: _isSubmitting ? null : _apply,
            child: Text(latest == null ? "Ajukan sekarang" : "Ajukan ulang"),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
        ],
      ),
    ];
  }

  Widget _history(List<SellerApplication> applications) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Riwayat pengajuan",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            for (final application in applications) ...[
              const Divider(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      application.createdLabel,
                      style: const TextStyle(color: MarketColors.body),
                    ),
                  ),
                  _statusBadge(application),
                ],
              ),
              if (application.adminNote.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  "CATATAN ADMIN",
                  style: TextStyle(
                    color: MarketColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  application.adminNote,
                  style: const TextStyle(color: MarketColors.body),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }

  static const _warning = Color(0xFFFCD34D); 

  Widget _notice(String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(color: color)),
    );
  }

  Widget _statusBadge(SellerApplication application) {
    final status = application.status;
    final color = status == "approved"
        ? MarketColors.brandSoft
        : status == "rejected"
        ? MarketColors.danger
        : _warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        application.statusLabel,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
