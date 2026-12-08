import "../models/garden_location.dart";
import "api.dart";

/// Pemanggilan web service Django REST Framework milik modul Peta Kebun.
///
/// | Aksi | Endpoint |
/// | --- | --- |
/// | Daftar lokasi aktif | `GET /map/api/locations/?q=&kind=` |
/// | Urut dari yang terdekat | `POST /map/api/nearby/` (koordinat di body, tidak disimpan server) |
/// | Lokasi saya / tambah | `GET`, `POST /map/api/mine/` (wajib login) |
/// | Detail / ubah / hapus | `GET`, `PATCH`, `DELETE /map/api/locations/<id>/` |
class MapApi {
  static const radiusOptionsKm = [1, 3, 5, 10, 25];

  /// Query string untuk daftar lokasi. Jenis dikirim dipisah koma (`kind=a,b`).
  static Map<String, dynamic>? listQuery(String query, Iterable<String> kinds) {
    final params = <String, dynamic>{};
    if (query.trim().isNotEmpty) params["q"] = query.trim();
    if (kinds.isNotEmpty) params["kind"] = kinds.join(",");
    return params.isEmpty ? null : params;
  }

  /// Body JSON untuk "dekat saya". `radiusKm` null = semua jarak.
  static Map<String, dynamic> nearbyBody(double lat, double lng, String query, Iterable<String> kinds, int? radiusKm) {
    return {"lat": lat, "lng": lng, "q": query.trim(), "kind": kinds.toList(), "radius_km": radiusKm};
  }

  static Future<List<GardenLocation>> locations({String query = "", Iterable<String> kinds = const []}) async {
    return parseLocations(await Api.get("/map/api/locations/", listQuery(query, kinds)));
  }

  static Future<List<GardenLocation>> nearby({
    required double lat,
    required double lng,
    String query = "",
    Iterable<String> kinds = const [],
    int? radiusKm,
  }) async {
    return parseLocations(await Api.post("/map/api/nearby/", nearbyBody(lat, lng, query, kinds, radiusKm)));
  }

  static Future<List<GardenLocation>> mine() async => parseLocations(await Api.get("/map/api/mine/"));

  static Future<GardenLocation> detail(int id) async => GardenLocation.fromJson(await Api.get("/map/api/locations/$id/"));

  static Future<GardenLocation> create(Map<String, dynamic> data) async =>
      GardenLocation.fromJson(await Api.post("/map/api/mine/", data));

  static Future<GardenLocation> update(int id, Map<String, dynamic> data) async =>
      GardenLocation.fromJson(await Api.patch("/map/api/locations/$id/", data));

  static Future<void> delete(int id) async {
    await Api.delete("/map/api/locations/$id/");
  }

  /// Jenis lokasi yang boleh dipilih di form. Server tetap memeriksa ulang hak aksesnya.
  static Future<List<String>> allowedKinds() async {
    try {
      final profile = await Api.get("/auth/api/profile/");
      if (profile is Map && profile["is_seller"] == true) return LocationKind.all;
    } catch (_) {
      // Profil gagal dimuat: tawarkan jenis kebun saja, server yang memutuskan.
    }
    return LocationKind.gardenKinds;
  }
}
