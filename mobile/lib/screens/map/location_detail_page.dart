import "package:flutter_map/flutter_map.dart";
import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";

import "../../models/garden_location.dart";
import "../../utils/map_api.dart";
import "../../widgets/market_map.dart";
import "../../widgets/market_theme.dart";
import "../login.dart";
import "location_widgets.dart";

/// Detail satu lokasi. Data awal dari daftar langsung ditampilkan, lalu diperbarui dari
/// `GET /map/api/locations/<id>/` (mis. alamat lengkap muncul setelah pengguna masuk).
class LocationDetailPage extends StatefulWidget {
  final GardenLocation location;

  const LocationDetailPage({super.key, required this.location});

  @override
  State<LocationDetailPage> createState() => _LocationDetailPageState();
}

class _LocationDetailPageState extends State<LocationDetailPage> {
  late GardenLocation _location = widget.location;
  bool _refreshing = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final fresh = await MapApi.detail(widget.location.id);
      if (!mounted) return;
      // Endpoint detail tidak menghitung jarak; pertahankan jarak dari halaman peta.
      setState(() => _location = _withDistance(fresh, widget.location));
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  GardenLocation _withDistance(GardenLocation fresh, GardenLocation old) {
    if (old.distanceLabel.isEmpty) return fresh;
    return GardenLocation.fromJson({
      ..._toJson(fresh),
      "distance_km": old.distanceKm,
      "distance_label": old.distanceLabel,
    });
  }

  Map<String, dynamic> _toJson(GardenLocation l) => {
    "id": l.id,
    "kind": l.kind,
    "kind_label": l.kindLabel,
    "name": l.name,
    "lat": l.lat,
    "lng": l.lng,
    "area": l.area,
    "description": l.description,
    "commodities": l.commodities,
    "schedule": l.schedule,
    "managed_by": l.managedBy,
    "photo_url": l.photoUrl,
    "address": l.address,
    "contact": l.contact,
    "detail_locked": l.detailLocked,
    "detail_login_required": l.detailLoginRequired,
    "detail_owner_only": l.detailOwnerOnly,
  };

  Future<void> _directions() async {
    final uri = Uri.parse(
      "https://www.google.com/maps/dir/?api=1&destination=${_location.lat},${_location.lng}",
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (!opened) showMessage(context, "Tidak bisa membuka aplikasi peta.", error: true);
  }

  Future<void> _login() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
    if (!mounted) return;
    setState(() => _refreshing = true);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final location = _location;
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const GlassBlur(),
          title: const Text("Detail Lokasi"),
          bottom: _refreshing
              ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
              : null,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 200,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: location.point,
                    initialZoom: 15,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    osmTiles(),
                    MarkerLayer(markers: [locationMarker(location, selected: true)]),
                    mapAttribution(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            LocationDetailsBody(location: location, onLogin: _login),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _directions,
              icon: const Icon(Icons.directions_outlined),
              label: const Text("Petunjuk arah"),
            ),
          ],
        ),
      ),
    );
  }
}

/// Isi detail lokasi tanpa peta (dipisah supaya mudah diuji dengan widget test).
class LocationDetailsBody extends StatelessWidget {
  final GardenLocation location;
  final VoidCallback? onLogin;

  const LocationDetailsBody({super.key, required this.location, this.onLogin});

  @override
  Widget build(BuildContext context) {
    final commodities = location.commodityList;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            KindBadge(kind: location.kind, label: location.kindLabel),
            if (location.distanceLabel.isNotEmpty)
              Text(
                "${location.distanceLabel} dari posisimu",
                style: const TextStyle(color: MarketColors.brandSoft, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          location.name,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.3),
        ),
        if (location.area.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(location.area, style: const TextStyle(color: MarketColors.muted, fontSize: 15)),
        ],
        const SizedBox(height: 16),
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (location.managedBy.isNotEmpty) _row(Icons.person_outline, "Dikelola oleh", location.managedBy),
              if (location.schedule.isNotEmpty) _row(Icons.schedule, "Jadwal", location.schedule),
              _row(Icons.place_outlined, "Koordinat", "${location.lat.toStringAsFixed(6)}, ${location.lng.toStringAsFixed(6)}"),
            ],
          ),
        ),
        if (commodities.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text("Komoditas", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: commodities.map((item) => Chip(label: Text(item))).toList(),
          ),
        ],
        if (location.description.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text("Tentang lokasi ini", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(location.description, style: const TextStyle(color: MarketColors.body, height: 1.5)),
        ],
        const SizedBox(height: 16),
        _privateDetails(),
      ],
    );
  }

  Widget _privateDetails() {
    if (location.hasDetails) {
      return Glass(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (location.address.isNotEmpty) _row(Icons.home_outlined, "Alamat lengkap", location.address),
            if (location.contact.isNotEmpty) _row(Icons.call_outlined, "Kontak", location.contact),
          ],
        ),
      );
    }
    if (location.detailLoginRequired) {
      return Glass(
        child: Row(
          children: [
            const Icon(Icons.lock_outline, color: MarketColors.muted),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Alamat lengkap dan kontak hanya untuk pengguna yang sudah masuk.",
                style: TextStyle(color: MarketColors.body),
              ),
            ),
            TextButton(onPressed: onLogin, child: const Text("Masuk")),
          ],
        ),
      );
    }
    if (location.detailOwnerOnly) {
      return const Glass(
        child: Row(
          children: [
            Icon(Icons.lock_outline, color: MarketColors.muted),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                "Pemilik memilih untuk tidak menampilkan alamat lengkap dan kontak.",
                style: TextStyle(color: MarketColors.body),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: MarketColors.brandSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
                const SizedBox(height: 2),
                SelectableText(value, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
