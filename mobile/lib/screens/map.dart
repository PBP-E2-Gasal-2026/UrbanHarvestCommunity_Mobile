import "dart:async";

import "package:flutter_map/flutter_map.dart";
import "package:geolocator/geolocator.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";

import "../models/garden_location.dart";
import "../utils/map_api.dart";
import "../widgets/left_drawer.dart";
import "../widgets/market_map.dart";
import "../widgets/market_theme.dart";
import "map/location_detail_page.dart";
import "map/location_widgets.dart";
import "map/my_locations_page.dart";

/// Halaman utama modul Peta Kebun: peta & daftar lokasi kebun, pencarian, filter jenis,
/// dan "dekat saya" dengan pilihan radius.
class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _searchController = TextEditingController();
  var _mapController = MapController();
  Timer? _debounce;

  List<GardenLocation> _locations = [];
  final Set<String> _kinds = {};
  GardenLocation? _selected;
  LatLng? _userPoint;
  int? _radiusKm;
  bool _listView = false;
  bool _loading = true;
  bool _locating = false;
  bool _mapReady = false;
  String? _error;

  /// Nomor request terakhir, supaya respons lama (mis. saat mengetik cepat) tidak menimpa yang baru.
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = _searchController.text;
      final user = _userPoint;
      final results = user == null
          ? await MapApi.locations(query: query, kinds: _kinds)
          : await MapApi.nearby(
              lat: user.latitude,
              lng: user.longitude,
              query: query,
              kinds: _kinds,
              radiusKm: _radiusKm,
            );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _locations = results;
        if (_selected != null) {
          _selected = results.where((loc) => loc.id == _selected!.id).firstOrNull;
        }
      });
      _fitToResults();
    } catch (e) {
      if (mounted && requestId == _requestId) setState(() => _error = e.toString());
    } finally {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _toggleKind(String kind) {
    setState(() {
      if (!_kinds.remove(kind)) _kinds.add(kind);
    });
    _load();
  }

  /// Arahkan kamera supaya semua marker (dan posisi pengguna) terlihat.
  void _fitToResults() {
    if (!_mapReady || _listView) return;
    final points = [..._locations.map((loc) => loc.point), if (_userPoint != null) _userPoint!];
    if (points.isEmpty) return;
    if (points.length == 1) {
      _mapController.move(points.first, 15);
      return;
    }
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.fromLTRB(48, 48, 48, 180),
        maxZoom: 16,
      ),
    );
  }

  Future<void> _nearMe() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) showMessage(context, "Aktifkan GPS/lokasi di HP kamu dulu.", error: true);
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) showMessage(context, "Izin lokasi ditolak.", error: true);
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      // Koordinat hanya dipakai untuk menghitung jarak pada request ini, tidak disimpan server.
      setState(() {
        _userPoint = LatLng(position.latitude, position.longitude);
        _radiusKm ??= 5;
      });
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, "Lokasi tidak bisa didapatkan.", error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _stopNearMe() {
    setState(() {
      _userPoint = null;
      _radiusKm = null;
    });
    _load();
  }

  void _setRadius(int? km) {
    setState(() => _radiusKm = km);
    _load();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _kinds.clear();
    });
    _load();
  }

  Future<void> _openDetail(GardenLocation location) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => LocationDetailPage(location: location)),
    );
  }

  Future<void> _openMine() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => const MyLocationsPage()));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const GlassBlur(),
          title: const Text("Peta Kebun"),
          actions: [
            IconButton(
              tooltip: "Lokasi saya",
              icon: const Icon(Icons.edit_location_alt_outlined),
              onPressed: _openMine,
            ),
          ],
        ),
        drawer: const LeftDrawer(),
        body: Column(
          children: [
            _header(),
            Expanded(child: _listView ? _list() : _map()),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final hasFilter = _searchController.text.trim().isNotEmpty || _kinds.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _loading ? "Memuat lokasi..." : _summary(),
                  style: const TextStyle(color: MarketColors.muted),
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: Colors.white,
                  selectedForegroundColor: MarketColors.surface,
                  foregroundColor: MarketColors.muted,
                  visualDensity: VisualDensity.compact,
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text("Peta")),
                  ButtonSegment(value: true, label: Text("Daftar")),
                ],
                selected: {_listView},
                onSelectionChanged: (value) {
                  setState(() {
                    _listView = value.first;
                    // Peta dibuat ulang saat kembali ke tampilan peta, jadi pakai controller baru.
                    _mapReady = false;
                    if (!_listView) _mapController = MapController();
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: _onSearch,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: "Cari kebun, wilayah, atau komoditas...",
              prefixIcon: const Icon(Icons.search, color: MarketColors.muted),
              suffixIcon: hasFilter
                  ? IconButton(tooltip: "Hapus filter", icon: const Icon(Icons.close), onPressed: _clearFilters)
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: LocationKind.all.map((kind) {
                final selected = _kinds.contains(kind);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: Icon(kindIcon(kind), size: 16, color: selected ? MarketColors.surface : kindColor(kind)),
                    label: Text(LocationKind.label(kind)),
                    selected: selected,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: selected ? MarketColors.surface : Colors.white),
                    onSelected: (_) => _toggleKind(kind),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          _nearMeBar(),
        ],
      ),
    );
  }

  String _summary() {
    final count = "${_locations.length} lokasi";
    if (_userPoint == null) return count;
    return _radiusKm == null ? "$count, terdekat dulu" : "$count dalam $_radiusKm km";
  }

  Widget _nearMeBar() {
    if (_userPoint == null) {
      return OutlinedButton.icon(
        onPressed: _locating ? null : _nearMe,
        icon: _locating
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.near_me_outlined),
        label: Text(_locating ? "Mencari posisimu..." : "Dekat saya"),
      );
    }
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InputChip(
              avatar: const Icon(Icons.near_me, size: 16, color: MarketColors.brandSoft),
              label: const Text("Dekat saya", style: TextStyle(color: MarketColors.brandSoft)),
              backgroundColor: MarketColors.brand.withValues(alpha: 0.2),
              side: BorderSide.none,
              deleteIconColor: MarketColors.brandSoft,
              onDeleted: _stopNearMe,
            ),
          ),
          ...[...MapApi.radiusOptionsKm, null].map((km) {
            final selected = _radiusKm == km;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(km == null ? "Semua jarak" : "$km km"),
                selected: selected,
                showCheckmark: false,
                labelStyle: TextStyle(color: selected ? MarketColors.surface : Colors.white),
                onSelected: (_) => _setRadius(km),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _map() {
    final user = _userPoint;
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: defaultCenter,
            initialZoom: 12,
            onTap: (tapPosition, point) => setState(() => _selected = null),
            onMapReady: () {
              _mapReady = true;
              _fitToResults();
            },
          ),
          children: [
            osmTiles(),
            if (user != null && _radiusKm != null)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: user,
                    radius: _radiusKm! * 1000.0,
                    useRadiusInMeter: true,
                    color: MarketColors.brand.withValues(alpha: 0.12),
                    borderColor: MarketColors.brandSoft.withValues(alpha: 0.6),
                    borderStrokeWidth: 1.5,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                ..._locations.map(
                  (loc) => locationMarker(
                    loc,
                    selected: loc.id == _selected?.id,
                    onTap: () => setState(() => _selected = loc),
                  ),
                ),
                if (user != null) userMarker(user),
              ],
            ),
            mapAttribution(),
          ],
        ),
        if (_loading)
          const Positioned(top: 12, left: 0, right: 0, child: Center(child: CircularProgressIndicator())),
        if (!_loading && _error != null)
          Center(child: _overlayMessage(_error!, retry: true))
        else if (!_loading && _locations.isEmpty)
          Center(child: _overlayMessage(_emptyText())),
        if (_selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: LocationCard(
                location: _selected!,
                onTap: () => _openDetail(_selected!),
                trailing: const Icon(Icons.chevron_right, color: MarketColors.muted),
              ),
            ),
          ),
      ],
    );
  }

  String _emptyText() {
    if (_userPoint != null && _radiusKm != null) {
      return "Tidak ada lokasi dalam $_radiusKm km. Coba perbesar radius.";
    }
    final hasFilter = _searchController.text.trim().isNotEmpty || _kinds.isNotEmpty;
    return hasFilter ? "Lokasi tidak ditemukan. Coba ubah kata kunci atau filter." : "Belum ada lokasi kebun.";
  }

  Widget _overlayMessage(String text, {bool retry = false}) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Glass(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
            if (retry) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text("Coba lagi")),
            ],
          ],
        ),
      ),
    );
  }

  Widget _list() {
    if (_loading && _locations.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyState(
        icon: Icons.wifi_off_outlined,
        message: _error!,
        action: OutlinedButton(onPressed: _load, child: const Text("Coba lagi")),
      );
    }
    if (_locations.isEmpty) return EmptyState(icon: Icons.map_outlined, message: _emptyText());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _locations.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final location = _locations[index];
          return LocationCard(location: location, onTap: () => _openDetail(location));
        },
      ),
    );
  }
}
