import "package:flutter_map/flutter_map.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";

import "market_theme.dart";

final defaultCenter = LatLng(-6.3628, 106.8269);

TileLayer osmTiles() {
  return TileLayer(
    urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
    userAgentPackageName: "com.example.urbanharvestcommunity",
  );
}

Widget mapAttribution() {
  return SimpleAttributionLayer.singleLink(text: "© OpenStreetMap");
}

class PinMarker extends StatelessWidget {
  final bool active;

  const PinMarker({super.key, this.active = true});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.location_on,
      size: 40,
      color: active ? MarketColors.brand : MarketColors.muted,
      shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
    );
  }
}

Marker pinAt(LatLng point, {bool active = true, VoidCallback? onTap}) {
  return Marker(
    point: point,
    width: 40,
    height: 40,
    alignment: Alignment.topCenter,
    child: GestureDetector(
      onTap: onTap,
      child: PinMarker(active: active),
    ),
  );
}
