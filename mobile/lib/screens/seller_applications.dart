import "package:material_ui/material_ui.dart";

import "../models/seller_application.dart";
import "../utils/api.dart";
import "../widgets/market_theme.dart";

// Halaman Admin 
class SellerApplicationsPage extends StatefulWidget {
  const SellerApplicationsPage({super.key});

  @override
  State<SellerApplicationsPage> createState() => _SellerApplicationsPageState();
}

class _SellerApplicationsPageState extends State<SellerApplicationsPage> {
  late Future<List<SellerApplication>> _applicationsFuture;

  final Map<int, TextEditingController> _noteControllers = {};

  @override
  void initState() {
    super.initState();
    _applicationsFuture = _fetchApplications();
  }

  @override
  void dispose() {
    for (final controller in _noteControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<List<SellerApplication>> _fetchApplications() async {
    final response = await Api.get("/auth/api/seller/applications/");
    return (response["applications"] as List)
        .map((item) => SellerApplication.fromJson(item))
        .toList();
  }

  TextEditingController _noteFor(int id) {
    return _noteControllers.putIfAbsent(id, () => TextEditingController());
  }

  Future<void> _review(SellerApplication application, String decision) async {
    try {
      await Api.post(
        "/auth/api/seller/applications/${application.id}/review/",
        {
          "decision": decision,
          "admin_note": _noteFor(application.id).text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Pengajuan berhasil ditinjau.")),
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
                    "Gagal memuat antrean: ${snapshot.error}",
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final applications = snapshot.data!;
            return RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  _applicationsFuture = _fetchApplications();
                });
                await _applicationsFuture;
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    "Antrean pengajuan penjual",
                    style: TextStyle(
                      fontFamily: "PlayfairDisplay",
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${applications.length} pengajuan menunggu tinjauan.",
                    style: const TextStyle(color: MarketColors.muted),
                  ),
                  const SizedBox(height: 20),
                  if (applications.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          "Tidak ada pengajuan yang menunggu. Semua sudah ditinjau.",
                          style: TextStyle(color: MarketColors.body),
                        ),
                      ),
                    ),
                  for (final application in applications)
                    _applicationCard(application),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _applicationCard(SellerApplication application) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    application.applicant,
                    style: const TextStyle(
                      color: MarketColors.brandSoft,
                      fontSize: 18,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCD34D).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    application.statusLabel,
                    style: const TextStyle(
                      color: Color(0xFFFCD34D),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "${application.email} · diajukan ${application.createdLabel}",
              style: const TextStyle(color: MarketColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            const Text(
              "Catatan untuk pemohon (opsional)",
              style: TextStyle(
                color: MarketColors.brandSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(controller: _noteFor(application.id), maxLines: 3),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton(
                  onPressed: () => _review(application, "approved"),
                  child: const Text("Setujui"),
                ),
                ElevatedButton(
                  onPressed: () => _review(application, "rejected"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MarketColors.danger.withValues(alpha: 0.2),
                    foregroundColor: MarketColors.danger,
                  ),
                  child: const Text("Tolak"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
