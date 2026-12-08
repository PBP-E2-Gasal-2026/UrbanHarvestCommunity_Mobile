import "package:flutter_map/flutter_map.dart";
import "package:geolocator/geolocator.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";

import "../../models/garden_location.dart";
import "../../utils/api.dart";
import "../../utils/map_api.dart";
import "../../widgets/market_map.dart";
import "../../widgets/market_theme.dart";
import "location_widgets.dart";

/// Nilai form lokasi. Nama field JSON sama dengan `LocationForm` di Django, sehingga
/// validasi di server memakai aturan yang persis sama dengan versi web.
class LocationFormValues {
  String kind;
  String name;
  String managedBy;
  String area;
  String commodities;
  String schedule;
  String description;
  String photoUrl;
  LatLng? point;
  String address;
  String contact;
  String detailVisibility;
  bool isActive;

  LocationFormValues({
    required this.kind,
    this.name = "",
    this.managedBy = "",
    this.area = "",
    this.commodities = "",
    this.schedule = "",
    this.description = "",
    this.photoUrl = "",
    this.point,
    this.address = "",
    this.contact = "",
    this.detailVisibility = DetailVisibility.members,
    this.isActive = true,
  });

  factory LocationFormValues.from(GardenLocation location) => LocationFormValues(
    kind: location.kind,
    name: location.name,
    managedBy: location.managedBy,
    area: location.area,
    commodities: location.commodities,
    schedule: location.schedule,
    description: location.description,
    photoUrl: location.photoUrl,
    point: location.point,
    address: location.address,
    contact: location.contact,
    detailVisibility: location.detailVisibility ?? DetailVisibility.members,
    isActive: location.isActive ?? true,
  );

  /// Koordinat dikirim sebagai teks 6 desimal (DecimalField 9,6 di Django).
  Map<String, dynamic> toJson() => {
    "kind": kind,
    "name": name.trim(),
    "managed_by": managedBy.trim(),
    "area": area.trim(),
    "commodities": commodities.trim(),
    "schedule": schedule.trim(),
    "description": description.trim(),
    "photo_url": photoUrl.trim(),
    "latitude": point?.latitude.toStringAsFixed(6),
    "longitude": point?.longitude.toStringAsFixed(6),
    "address": address.trim(),
    "contact_info": contact.trim(),
    "detail_visibility": detailVisibility,
    "is_active": isActive,
  };
}

/// Ubah pesan error API ("field: pesan" per baris, lihat `Api._handle`) menjadi map per field.
Map<String, String> parseFieldErrors(String message) {
  final errors = <String, String>{};
  for (final line in message.split("\n")) {
    final index = line.indexOf(": ");
    if (index <= 0) continue;
    errors[line.substring(0, index)] = line.substring(index + 2);
  }
  return errors;
}

/// Tambah lokasi (`POST /map/api/mine/`) atau ubah lokasi (`PATCH /map/api/locations/<id>/`).
class LocationFormPage extends StatefulWidget {
  final GardenLocation? location;

  const LocationFormPage({super.key, this.location});

  @override
  State<LocationFormPage> createState() => _LocationFormPageState();
}

class _LocationFormPageState extends State<LocationFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _mapController = MapController();
  late final LocationFormValues _values = widget.location == null
      ? LocationFormValues(kind: LocationKind.communityGarden)
      : LocationFormValues.from(widget.location!);

  List<String> _kinds = LocationKind.gardenKinds;
  Map<String, String> _serverErrors = {};
  String? _generalError;
  bool _saving = false;
  bool _locating = false;

  bool get _isEdit => widget.location != null;

  @override
  void initState() {
    super.initState();
    _loadKinds();
  }

  Future<void> _loadKinds() async {
    final kinds = await MapApi.allowedKinds();
    if (!mounted) return;
    setState(() {
      // Saat edit, jenis lama tetap ditampilkan walaupun hak akses sudah berubah.
      _kinds = {...kinds, if (_isEdit) _values.kind}.toList();
      if (!_kinds.contains(_values.kind)) _values.kind = _kinds.first;
    });
  }

  void _setPoint(LatLng point, {bool move = false}) {
    setState(() {
      _values.point = point;
      _serverErrors.remove("latitude");
      _serverErrors.remove("longitude");
    });
    if (move) _mapController.move(point, 16);
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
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
      if (!mounted) return;
      _setPoint(LatLng(position.latitude, position.longitude), move: true);
    } catch (e) {
      if (mounted) showMessage(context, "Lokasi tidak bisa didapatkan.", error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _serverErrors = {};
      _generalError = null;
    });
    final formValid = _formKey.currentState!.validate();
    if (_values.point == null) {
      setState(() => _serverErrors = {"latitude": "Ketuk peta untuk menandai lokasi."});
    }
    if (!formValid || _values.point == null) return;
    _formKey.currentState!.save();

    setState(() => _saving = true);
    try {
      final data = _values.toJson();
      final saved = _isEdit ? await MapApi.update(widget.location!.id, data) : await MapApi.create(data);
      if (mounted) Navigator.pop(context, saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      final fieldErrors = parseFieldErrors(e.message);
      setState(() {
        _serverErrors = fieldErrors;
        _generalError = fieldErrors.isEmpty ? e.message : "Periksa lagi isian yang ditandai merah.";
      });
    } catch (e) {
      if (mounted) setState(() => _generalError = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarketPage(
      child: Scaffold(
        appBar: AppBar(
          flexibleSpace: const GlassBlur(),
          title: Text(_isEdit ? "Ubah Lokasi" : "Tambah Lokasi"),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (_generalError != null) ...[
                Glass(
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: MarketColors.danger),
                      const SizedBox(width: 12),
                      Expanded(child: Text(_generalError!, style: const TextStyle(color: Colors.white))),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _section("Informasi lokasi"),
              DropdownButtonFormField<String>(
                initialValue: _values.kind,
                key: ValueKey(_kinds.join()),
                isExpanded: true,
                dropdownColor: MarketColors.surface2,
                decoration: InputDecoration(labelText: "Jenis lokasi", errorText: _serverErrors["kind"]),
                items: _kinds
                    .map(
                      (kind) => DropdownMenuItem(
                        value: kind,
                        child: Row(
                          children: [
                            Icon(kindIcon(kind), size: 18, color: kindColor(kind)),
                            const SizedBox(width: 8),
                            Text(LocationKind.label(kind)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _values.kind = value!),
              ),
              const SizedBox(height: 12),
              _field(
                "name",
                "Nama lokasi",
                _values.name,
                (v) => _values.name = v,
                maxLength: 120,
                validator: (v) => (v == null || v.trim().isEmpty) ? "Nama lokasi wajib diisi." : null,
              ),
              _field(
                "managed_by",
                "Nama pemilik atau komunitas",
                _values.managedBy,
                (v) => _values.managedBy = v,
                maxLength: 120,
                hint: "Kosongkan untuk memakai username-mu",
              ),
              _field("area", "Wilayah", _values.area, (v) => _values.area = v, maxLength: 120, hint: "Contoh: Beji, Depok"),
              _field(
                "commodities",
                "Komoditas yang tersedia",
                _values.commodities,
                (v) => _values.commodities = v,
                maxLength: 200,
                hint: "Pisahkan dengan koma, mis. Selada, kangkung, cabai",
              ),
              _field(
                "schedule",
                "Jadwal buka / pengambilan",
                _values.schedule,
                (v) => _values.schedule = v,
                maxLength: 120,
                hint: "Contoh: Sabtu 08.00–11.00",
              ),
              _field(
                "description",
                "Deskripsi singkat",
                _values.description,
                (v) => _values.description = v,
                maxLength: 300,
                maxLines: 3,
              ),
              _field(
                "photo_url",
                "Tautan foto (opsional)",
                _values.photoUrl,
                (v) => _values.photoUrl = v,
                keyboardType: TextInputType.url,
                validator: (v) {
                  final text = v?.trim() ?? "";
                  if (text.isEmpty) return null;
                  final uri = Uri.tryParse(text);
                  return uri != null && uri.hasScheme && uri.host.isNotEmpty ? null : "Masukkan tautan yang valid.";
                },
              ),
              const SizedBox(height: 8),
              _section("Titik di peta"),
              _pointPicker(),
              const SizedBox(height: 20),
              _section("Alamat & kontak"),
              _field(
                "address",
                "Alamat lengkap",
                _values.address,
                (v) => _values.address = v,
                maxLength: 255,
                hint: "Nama jalan, nomor, patokan",
              ),
              _field(
                "contact_info",
                "Kontak (opsional)",
                _values.contact,
                (v) => _values.contact = v,
                maxLength: 150,
                hint: "Nomor WhatsApp atau email",
              ),
              DropdownButtonFormField<String>(
                initialValue: _values.detailVisibility,
                dropdownColor: MarketColors.surface2,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: "Siapa yang boleh melihat alamat & kontak",
                  errorText: _serverErrors["detail_visibility"],
                ),
                items: DetailVisibility.labels.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (value) => setState(() => _values.detailVisibility = value!),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: MarketColors.brandSoft,
                title: const Text("Tampilkan di peta"),
                subtitle: const Text(
                  "Matikan untuk menyembunyikan sementara tanpa menghapus.",
                  style: TextStyle(color: MarketColors.muted),
                ),
                value: _values.isActive,
                onChanged: (value) => setState(() => _values.isActive = value),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_isEdit ? "Simpan perubahan" : "Tambahkan ke peta"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
    );
  }

  Widget _field(
    String key,
    String label,
    String initial,
    void Function(String) onSaved, {
    int? maxLength,
    int maxLines = 1,
    String? hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: TextFormField(
        initialValue: initial,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label, hintText: hint, errorText: _serverErrors[key]),
        validator: validator,
        onChanged: (value) {
          onSaved(value);
          if (_serverErrors.containsKey(key)) setState(() => _serverErrors.remove(key));
        },
        onSaved: (value) => onSaved(value ?? ""),
      ),
    );
  }

  Widget _pointPicker() {
    final point = _values.point;
    final error = _serverErrors["latitude"] ?? _serverErrors["longitude"] ?? _serverErrors["__all__"];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 240,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: point ?? defaultCenter,
                initialZoom: point == null ? 12 : 16,
                onTap: (tapPosition, tapped) => _setPoint(tapped),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                osmTiles(),
                if (point != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: LocationPin(kind: _values.kind, selected: true),
                      ),
                    ],
                  ),
                mapAttribution(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                point == null
                    ? "Ketuk peta untuk menandai lokasi."
                    : "${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}",
                style: TextStyle(color: error != null ? MarketColors.danger : MarketColors.muted),
              ),
            ),
            TextButton.icon(
              onPressed: _locating ? null : _useMyLocation,
              icon: const Icon(Icons.my_location, size: 18),
              label: const Text("Pakai lokasiku"),
            ),
          ],
        ),
        if (error != null) Text(error, style: const TextStyle(color: MarketColors.danger, fontSize: 12)),
      ],
    );
  }
}
