import "package:material_ui/material_ui.dart";

import "../../models/garden_location.dart";
import "../../utils/api.dart";
import "../../utils/map_api.dart";
import "../../widgets/market_theme.dart";
import "../login.dart";
import "location_detail_page.dart";
import "location_form_page.dart";
import "location_widgets.dart";

/// "Lokasi saya": daftar lokasi milik pengguna, plus tambah, ubah, dan hapus.
class MyLocationsPage extends StatefulWidget {
  const MyLocationsPage({super.key});

  @override
  State<MyLocationsPage> createState() => _MyLocationsPageState();
}

class _MyLocationsPageState extends State<MyLocationsPage> {
  List<GardenLocation> _locations = [];
  bool _loading = true;
  String? _error;
  int? _errorStatus;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _errorStatus = null;
    });
    try {
      final locations = await MapApi.mine();
      if (mounted) setState(() => _locations = locations);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorStatus = e.status;
        _error = e.status == 403
            ? "Akunmu belum bisa menambahkan lokasi. Hubungi Admin bila ini keliru."
            : e.message;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm([GardenLocation? location]) async {
    final saved = await Navigator.push<GardenLocation>(
      context,
      MaterialPageRoute(builder: (context) => LocationFormPage(location: location)),
    );
    if (!mounted) return;
    if (saved == null) return;
    showMessage(context, location == null ? "Lokasi \"${saved.name}\" ditambahkan." : "Lokasi \"${saved.name}\" diperbarui.");
    _load();
  }

  Future<void> _delete(GardenLocation location) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: marketTheme,
        child: AlertDialog(
          title: const Text("Hapus lokasi?"),
          content: Text("\"${location.name}\" akan dihapus dari peta dan tidak bisa dikembalikan."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Hapus", style: TextStyle(color: MarketColors.danger)),
            ),
          ],
        ),
      ),
    );
    if (yes != true) return;
    try {
      await MapApi.delete(location.id);
      if (!mounted) return;
      showMessage(context, "Lokasi \"${location.name}\" dihapus.");
      _load();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _login() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = !_loading && _error == null;
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(flexibleSpace: const GlassBlur(), title: const Text("Lokasi Saya")),
        floatingActionButton: canAdd
            ? FloatingActionButton.extended(
                onPressed: () => _openForm(),
                backgroundColor: MarketColors.brand,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text("Tambah lokasi"),
              )
            : null,
        body: _body(),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_errorStatus == 401) {
      return EmptyState(
        icon: Icons.lock_outline,
        message: "Masuk dulu untuk mengelola lokasi kebun milikmu.",
        action: ElevatedButton(onPressed: _login, child: const Text("Masuk")),
      );
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        message: _error!,
        action: _errorStatus == 403 ? null : OutlinedButton(onPressed: _load, child: const Text("Coba lagi")),
      );
    }
    if (_locations.isEmpty) {
      return EmptyState(
        icon: Icons.add_location_alt_outlined,
        message: "Kamu belum punya lokasi di peta.\nTambahkan kebun atau titik pengambilanmu.",
        action: ElevatedButton(onPressed: () => _openForm(), child: const Text("Tambah lokasi")),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: _locations.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final location = _locations[index];
          return LocationCard(
            location: location,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LocationDetailPage(location: location)),
            ),
            trailing: PopupMenuButton<String>(
              tooltip: "Kelola",
              icon: const Icon(Icons.more_vert, color: MarketColors.muted),
              onSelected: (value) {
                if (value == "edit") _openForm(location);
                if (value == "delete") _delete(location);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: "edit", child: Text("Ubah")),
                PopupMenuItem(value: "delete", child: Text("Hapus")),
              ],
            ),
          );
        },
      ),
    );
  }
}
