import "package:latlong2/latlong.dart";

/// Jenis lokasi di Peta Kebun. Nilai string harus sama dengan `Location.Kind` di Django.
class LocationKind {
  static const communityGarden = "community_garden";
  static const farmerGarden = "farmer_garden";
  static const merchant = "merchant";
  static const pickupPoint = "pickup_point";

  static const all = [communityGarden, farmerGarden, merchant, pickupPoint];

  /// Petani boleh membuat dua jenis ini; Petani–Penjual boleh semua jenis.
  static const gardenKinds = [communityGarden, farmerGarden];

  static const labels = {
    communityGarden: "Kebun komunitas",
    farmerGarden: "Kebun petani",
    merchant: "Merchant",
    pickupPoint: "Titik pengambilan",
  };

  static String label(String kind) => labels[kind] ?? kind;
}

/// Siapa yang boleh melihat alamat lengkap & kontak (`Location.DetailVisibility`).
class DetailVisibility {
  static const private = "private";
  static const members = "members";
  static const public = "public";

  static const labels = {
    private: "Hanya saya",
    members: "Pengguna yang sudah masuk",
    public: "Semua orang",
  };
}

/// Satu lokasi dari endpoint `/map/api/...` (lihat `map_module/services.py::serialize_location`).
class GardenLocation {
  final int id;
  final String kind;
  final String kindLabel;
  final String name;
  final double lat;
  final double lng;
  final String area;
  final String description;
  final String commodities;
  final String schedule;
  final String managedBy;
  final String photoUrl;
  final String address;
  final String contact;

  /// Ada alamat/kontak, tetapi disembunyikan untuk pengguna ini.
  final bool detailLocked;
  final bool detailLoginRequired;
  final bool detailOwnerOnly;

  /// Hanya terisi dari endpoint "dekat saya".
  final double? distanceKm;
  final String distanceLabel;

  /// Hanya terisi dari endpoint "Lokasi saya" (pemilik/Admin).
  final bool? isActive;
  final String? detailVisibility;

  GardenLocation({
    required this.id,
    required this.kind,
    required this.kindLabel,
    required this.name,
    required this.lat,
    required this.lng,
    this.area = "",
    this.description = "",
    this.commodities = "",
    this.schedule = "",
    this.managedBy = "",
    this.photoUrl = "",
    this.address = "",
    this.contact = "",
    this.detailLocked = false,
    this.detailLoginRequired = false,
    this.detailOwnerOnly = false,
    this.distanceKm,
    this.distanceLabel = "",
    this.isActive,
    this.detailVisibility,
  });

  factory GardenLocation.fromJson(Map<String, dynamic> json) {
    final kind = (json["kind"] ?? "") as String;
    return GardenLocation(
      id: json["id"],
      kind: kind,
      kindLabel: json["kind_label"] ?? LocationKind.label(kind),
      name: json["name"] ?? "",
      lat: (json["lat"] as num).toDouble(),
      lng: (json["lng"] as num).toDouble(),
      area: json["area"] ?? "",
      description: json["description"] ?? "",
      commodities: json["commodities"] ?? "",
      schedule: json["schedule"] ?? "",
      managedBy: json["managed_by"] ?? "",
      photoUrl: json["photo_url"] ?? "",
      address: json["address"] ?? "",
      contact: json["contact"] ?? "",
      detailLocked: json["detail_locked"] ?? false,
      detailLoginRequired: json["detail_login_required"] ?? false,
      detailOwnerOnly: json["detail_owner_only"] ?? false,
      distanceKm: (json["distance_km"] as num?)?.toDouble(),
      distanceLabel: json["distance_label"] ?? "",
      isActive: json["is_active"],
      detailVisibility: json["detail_visibility"],
    );
  }

  LatLng get point => LatLng(lat, lng);

  List<String> get commodityList =>
      commodities.split(",").map((item) => item.trim()).where((item) => item.isNotEmpty).toList();

  bool get hasDetails => address.isNotEmpty || contact.isNotEmpty;

  bool get isGarden => LocationKind.gardenKinds.contains(kind);
}

/// Hasil daftar lokasi: `{"count": n, "results": [...]}`.
List<GardenLocation> parseLocations(dynamic data) {
  final results = (data is Map ? data["results"] : data) as List? ?? const [];
  return results.map((item) => GardenLocation.fromJson(item as Map<String, dynamic>)).toList();
}
