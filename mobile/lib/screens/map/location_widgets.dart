import "package:flutter_map/flutter_map.dart";
import "package:latlong2/latlong.dart";
import "package:material_ui/material_ui.dart";

import "../../models/garden_location.dart";
import "../../widgets/market_theme.dart";

/// Warna per jenis lokasi, selaras dengan badge di versi web (design system Figma).
Color kindColor(String kind) {
  switch (kind) {
    case LocationKind.communityGarden:
      return MarketColors.brandHover;
    case LocationKind.farmerGarden:
      return const Color(0xFF84CC16);
    case LocationKind.merchant:
      return const Color(0xFFF59E0B);
    case LocationKind.pickupPoint:
      return const Color(0xFF38BDF8);
    default:
      return MarketColors.muted;
  }
}

IconData kindIcon(String kind) {
  switch (kind) {
    case LocationKind.communityGarden:
      return Icons.groups_2_outlined;
    case LocationKind.farmerGarden:
      return Icons.yard_outlined;
    case LocationKind.merchant:
      return Icons.storefront_outlined;
    case LocationKind.pickupPoint:
      return Icons.inventory_2_outlined;
    default:
      return Icons.place_outlined;
  }
}

class KindBadge extends StatelessWidget {
  final String kind;
  final String? label;

  const KindBadge({super.key, required this.kind, this.label});

  @override
  Widget build(BuildContext context) {
    final color = kindColor(kind);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(kindIcon(kind), size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label ?? LocationKind.label(kind),
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Pin peta berwarna sesuai jenis; pin terpilih dibuat lebih besar.
class LocationPin extends StatelessWidget {
  final String kind;
  final bool selected;

  const LocationPin({super.key, required this.kind, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.location_on,
      size: selected ? 48 : 38,
      color: kindColor(kind),
      shadows: const [Shadow(color: Colors.black87, blurRadius: 6)],
    );
  }
}

Marker locationMarker(GardenLocation location, {bool selected = false, VoidCallback? onTap}) {
  final size = selected ? 48.0 : 38.0;
  return Marker(
    key: ValueKey("pin-${location.id}"),
    point: location.point,
    width: size,
    height: size,
    alignment: Alignment.topCenter,
    child: GestureDetector(
      onTap: onTap,
      child: LocationPin(kind: location.kind, selected: selected),
    ),
  );
}

/// Titik biru posisi pengguna untuk fitur "dekat saya".
Marker userMarker(LatLng point) {
  return Marker(
    point: point,
    width: 22,
    height: 22,
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xFF3B82F6),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 6)],
      ),
    ),
  );
}

/// Kartu ringkas satu lokasi (dipakai di daftar dan di panel bawah peta).
class LocationCard extends StatelessWidget {
  final GardenLocation location;
  final VoidCallback? onTap;
  final Widget? trailing;

  const LocationCard({super.key, required this.location, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final commodities = location.commodityList;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: ProductImage(url: location.photoUrl, name: location.name, fontSize: 28),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        KindBadge(kind: location.kind, label: location.kindLabel),
                        if (location.distanceLabel.isNotEmpty)
                          Text(
                            location.distanceLabel,
                            style: const TextStyle(color: MarketColors.brandSoft, fontWeight: FontWeight.w600),
                          ),
                        if (location.isActive == false)
                          const Text("Disembunyikan", style: TextStyle(color: MarketColors.danger, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      location.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                    if (location.area.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(location.area, style: const TextStyle(color: MarketColors.muted)),
                    ],
                    if (location.schedule.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.schedule, size: 14, color: MarketColors.muted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location.schedule,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: MarketColors.body, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (commodities.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        commodities.join(" · "),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: MarketColors.body, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
