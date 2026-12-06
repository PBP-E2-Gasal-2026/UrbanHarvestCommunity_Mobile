import "dart:convert";

import "package:flutter_map/flutter_map.dart";
import "package:geolocator/geolocator.dart";
import "package:http/http.dart" as http;
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";

import "../../widgets/market_map.dart";
import "../../widgets/market_theme.dart";

class LocationPickerPage extends StatefulWidget {
  final LatLng? initial;

  const LocationPickerPage({super.key, this.initial});

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final _mapController = MapController();
  final _searchController = TextEditingController();
  LatLng? _point;
  List<Map<String, dynamic>> _places = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _point = widget.initial;
  }

  void _setPoint(LatLng point, {bool move = false}) {
    setState(() {
      _point = point;
      _places = [];
    });
    if (move) _mapController.move(point, 17);
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _searching = true);
    try {
      final uri = Uri.https("nominatim.openstreetmap.org", "/search", {
        "q": query,
        "format": "json",
        "limit": "5",
        "countrycodes": "id",
      });
      final res = await http.get(uri, headers: {"User-Agent": "UrbanHarvestCommunity/1.0"});
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      setState(() => _places = data.cast<Map<String, dynamic>>());
      if (data.isEmpty && mounted) showMessage(context, "Alamat tidak ditemukan.", error: true);
    } catch (e) {
      if (mounted) showMessage(context, "Gagal mencari alamat.", error: true);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _myLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) showMessage(context, "Izin lokasi ditolak.", error: true);
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      _setPoint(LatLng(position.latitude, position.longitude), move: true);
    } catch (e) {
      if (mounted) showMessage(context, "Lokasi tidak bisa didapatkan.", error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const GlassBlur(),
          title: const Text("Titik Pengambilan"),
          actions: [IconButton(tooltip: "Lokasi saya", icon: const Icon(Icons.my_location), onPressed: _myLocation)],
        ),
        body: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _point ?? defaultCenter,
                initialZoom: _point == null ? 12 : 16,
                onTap: (_, point) => _setPoint(point),
              ),
              children: [
                osmTiles(),
                if (_point != null) MarkerLayer(markers: [pinAt(_point!)]),
                mapAttribution(),
              ],
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Column(
                children: [
                  Material(
                    color: MarketColors.surface2,
                    borderRadius: BorderRadius.circular(999),
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        hintText: "Cari alamat atau nama tempat",
                        prefixIcon: const Icon(Icons.search, color: MarketColors.muted),
                        suffixIcon: _searching
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                  ),
                  if (_places.isNotEmpty)
                    Card(
                      margin: const EdgeInsets.only(top: 8),
                      color: MarketColors.surface2,
                      child: Column(
                        children: _places
                            .map(
                              (place) => ListTile(
                                dense: true,
                                leading: const Icon(Icons.place_outlined, color: MarketColors.muted),
                                title: Text(place["display_name"], maxLines: 2, overflow: TextOverflow.ellipsis),
                                onTap: () => _setPoint(
                                  LatLng(double.parse(place["lat"]), double.parse(place["lon"])),
                                  move: true,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.all(16),
            color: MarketColors.surface,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _point == null
                        ? "Ketuk peta untuk menandai titik."
                        : "${_point!.latitude.toStringAsFixed(6)}, ${_point!.longitude.toStringAsFixed(6)}",
                    style: const TextStyle(color: MarketColors.muted),
                  ),
                ),
                ElevatedButton(
                  onPressed: _point == null ? null : () => Navigator.pop(context, _point),
                  child: const Text("Pakai titik ini"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
