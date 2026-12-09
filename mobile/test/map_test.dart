import "package:flutter_test/flutter_test.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";
import "package:urbanharvestcommunity/models/garden_location.dart";
import "package:urbanharvestcommunity/screens/map/location_detail_page.dart";
import "package:urbanharvestcommunity/screens/map/location_form_page.dart";
import "package:urbanharvestcommunity/screens/map/location_widgets.dart";
import "package:urbanharvestcommunity/utils/map_api.dart";
import "package:urbanharvestcommunity/widgets/market_theme.dart";

/// Contoh respons `GET /map/api/locations/` (bentuk dari `serialize_location` di Django).
Map<String, dynamic> _json({
  int id = 1,
  String kind = "community_garden",
  String address = "",
  String contact = "",
  bool locked = false,
  bool loginRequired = false,
  bool ownerOnly = false,
  double? distanceKm,
  String distanceLabel = "",
}) => {
  "id": id,
  "kind": kind,
  "kind_label": "Kebun komunitas",
  "kind_short": "Komunitas",
  "badge_tone": "brand",
  "name": "Kebun Komunitas Kukusan",
  "lat": -6.36812,
  "lng": 106.82241,
  "area": "Kukusan, Depok",
  "description": "Kebun bersama warga.",
  "commodities": "Selada, kangkung, , bayam",
  "schedule": "Sabtu 07.00–10.00",
  "managed_by": "Warga RW 05",
  "photo_url": "",
  "detail_url": "/map/locations/$id/",
  "store_url": null,
  "address": address,
  "contact": contact,
  "detail_locked": locked,
  "detail_login_required": loginRequired,
  "detail_owner_only": ownerOnly,
  "distance_km": distanceKm,
  "distance_label": distanceLabel,
};

Widget _host(Widget child) => MaterialApp(
  home: MarketPage(
    child: Scaffold(
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

void main() {
  group("GardenLocation.fromJson", () {
    test("membaca semua field publik dan koordinat", () {
      final location = GardenLocation.fromJson(_json());

      expect(location.id, 1);
      expect(location.kind, LocationKind.communityGarden);
      expect(location.point, const LatLng(-6.36812, 106.82241));
      expect(location.commodityList, ["Selada", "kangkung", "bayam"]);
      expect(location.isGarden, isTrue);
      expect(location.hasDetails, isFalse);
      expect(location.distanceKm, isNull);
      expect(location.isActive, isNull);
    });

    test("membaca jarak dari endpoint dekat saya dan field kelola", () {
      final location = GardenLocation.fromJson({
        ..._json(kind: "pickup_point", distanceKm: 1.234, distanceLabel: "1,2 km"),
        "is_active": false,
        "detail_visibility": "private",
      });

      expect(location.distanceKm, 1.234);
      expect(location.distanceLabel, "1,2 km");
      expect(location.isActive, isFalse);
      expect(location.detailVisibility, DetailVisibility.private);
      expect(location.isGarden, isFalse);
    });

    test("parseLocations membaca {count, results}", () {
      final list = parseLocations({
        "count": 2,
        "results": [_json(id: 1), _json(id: 2)],
      });
      expect(list.map((l) => l.id), [1, 2]);
      expect(parseLocations({"count": 0, "results": []}), isEmpty);
    });
  });

  group("MapApi", () {
    test("listQuery hanya mengirim parameter yang diisi", () {
      expect(MapApi.listQuery("  ", const []), isNull);
      expect(MapApi.listQuery(" kangkung ", ["merchant", "pickup_point"]), {
        "q": "kangkung",
        "kind": "merchant,pickup_point",
      });
    });

    test("nearbyBody mengirim koordinat, filter, dan radius", () {
      expect(MapApi.nearbyBody(-6.36, 106.82, " cabai ", {"farmer_garden"}, 5), {
        "lat": -6.36,
        "lng": 106.82,
        "q": "cabai",
        "kind": ["farmer_garden"],
        "radius_km": 5,
      });
      expect(MapApi.nearbyBody(-6.36, 106.82, "", const [], null)["radius_km"], isNull);
    });
  });

  group("Form lokasi", () {
    test("toJson memakai nama field LocationForm Django dan 6 desimal", () {
      final values = LocationFormValues(
        kind: LocationKind.farmerGarden,
        name: "  Kebun Atap  ",
        point: const LatLng(-6.3681234567, 106.8224),
        contact: "0812",
        isActive: false,
      );
      final json = values.toJson();

      expect(json["name"], "Kebun Atap");
      expect(json["latitude"], "-6.368123");
      expect(json["longitude"], "106.822400");
      expect(json["contact_info"], "0812");
      expect(json["detail_visibility"], DetailVisibility.members);
      expect(json["is_active"], isFalse);
    });

    test("LocationFormValues.from mengisi ulang data lokasi lama", () {
      final location = GardenLocation.fromJson({..._json(address: "Jl. Melati"), "detail_visibility": "public"});
      final values = LocationFormValues.from(location);

      expect(values.name, location.name);
      expect(values.point, location.point);
      expect(values.address, "Jl. Melati");
      expect(values.detailVisibility, DetailVisibility.public);
      expect(values.isActive, isTrue);
    });

    test("parseFieldErrors memetakan pesan error per field", () {
      expect(parseFieldErrors("kind: Anda tidak berhak.\nlatitude: Wajib diisi."), {
        "kind": "Anda tidak berhak.",
        "latitude": "Wajib diisi.",
      });
      expect(parseFieldErrors("Silakan masuk terlebih dahulu."), isEmpty);
    });
  });

  group("Widget", () {
    testWidgets("LocationCard menampilkan nama, jenis, wilayah, dan jarak", (tester) async {
      final location = GardenLocation.fromJson(_json(distanceKm: 0.8, distanceLabel: "800 m"));
      var tapped = false;
      await tester.pumpWidget(_host(LocationCard(location: location, onTap: () => tapped = true)));

      expect(find.text("Kebun Komunitas Kukusan"), findsOneWidget);
      expect(find.text("Kebun komunitas"), findsOneWidget);
      expect(find.text("Kukusan, Depok"), findsOneWidget);
      expect(find.text("800 m"), findsOneWidget);

      await tester.tap(find.text("Kebun Komunitas Kukusan"));
      expect(tapped, isTrue);
    });

    testWidgets("detail meminta login bila alamat disembunyikan untuk tamu", (tester) async {
      final location = GardenLocation.fromJson(_json(locked: true, loginRequired: true));
      var askedLogin = false;
      await tester.pumpWidget(
        _host(LocationDetailsBody(location: location, onLogin: () => askedLogin = true)),
      );

      expect(find.textContaining("hanya untuk pengguna yang sudah masuk"), findsOneWidget);
      await tester.tap(find.text("Masuk"));
      expect(askedLogin, isTrue);
    });

    testWidgets("detail menampilkan alamat & kontak bila boleh dilihat", (tester) async {
      final location = GardenLocation.fromJson(_json(address: "Jl. Kukusan Raya", contact: "0812-0000"));
      await tester.pumpWidget(_host(LocationDetailsBody(location: location)));

      expect(find.text("Jl. Kukusan Raya"), findsOneWidget);
      expect(find.text("0812-0000"), findsOneWidget);
      expect(find.text("Selada"), findsOneWidget);
      expect(find.textContaining("sudah masuk"), findsNothing);
    });

    testWidgets("detail memberi tahu bila hanya pemilik yang boleh melihat", (tester) async {
      final location = GardenLocation.fromJson(_json(locked: true, ownerOnly: true));
      await tester.pumpWidget(_host(LocationDetailsBody(location: location)));

      expect(find.textContaining("Pemilik memilih"), findsOneWidget);
    });
  });
}
