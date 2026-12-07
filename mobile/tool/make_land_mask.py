"""Rasterisasi Natural Earth 110m land menjadi bitmask 2 derajat (180 x 90).

Dipakai globe di landing (lib/screens/landing/dotted_globe.dart). Cara membuat ulang:
  curl -LO https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson
  python3 tool/make_land_mask.py ne_110m_land.geojson lib/screens/landing/land_mask.g.dart

Bit (row, col): row 0 = lintang 89 (pusat sel), naik ke selatan; col 0 = bujur -179.
Output: file Dart berisi konstanta base64.
"""
import base64
import json
import sys

STEP = 2
COLS, ROWS = 360 // STEP, 180 // STEP


def inside(x, y, ring):
    hit = False
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, yi = ring[i][0], ring[i][1]
        xj, yj = ring[j][0], ring[j][1]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def main(src, out):
    data = json.load(open(src))
    polygons = []
    for feature in data["features"]:
        geom = feature["geometry"]
        coords = geom["coordinates"]
        polys = [coords] if geom["type"] == "Polygon" else coords
        for poly in polys:
            ring = poly[0]
            xs = [p[0] for p in ring]
            ys = [p[1] for p in ring]
            polygons.append((min(xs), max(xs), min(ys), max(ys), poly))

    bits = bytearray((COLS * ROWS + 7) // 8)
    land = 0
    for row in range(ROWS):
        lat = 90 - STEP / 2 - row * STEP
        for col in range(COLS):
            lon = -180 + STEP / 2 + col * STEP
            for x0, x1, y0, y1, poly in polygons:
                if not (x0 <= lon <= x1 and y0 <= lat <= y1):
                    continue
                if inside(lon, lat, poly[0]) and not any(inside(lon, lat, hole) for hole in poly[1:]):
                    index = row * COLS + col
                    bits[index >> 3] |= 1 << (index & 7)
                    land += 1
                    break

    encoded = base64.b64encode(bytes(bits)).decode()
    lines = [encoded[i : i + 100] for i in range(0, len(encoded), 100)]
    body = "\n".join(f'    "{line}"' for line in lines)
    with open(out, "w") as fh:
        fh.write(
            "// GENERATED dari Natural Earth 110m land (domain publik), sel 2 derajat.\n"
            "// Jangan diedit manual; buat ulang dengan tool/make_land_mask.py.\n\n"
            f"const int landMaskCols = {COLS};\n"
            f"const int landMaskRows = {ROWS};\n"
            f"const int landMaskStep = {STEP};\n\n"
            "/// Bit (row, col): row 0 = lintang 89, col 0 = bujur -179; 1 = daratan.\n"
            "const String landMaskBase64 =\n"
            f"{body};\n"
        )
    print(f"land cells {land}/{COLS * ROWS}, bytes {len(bits)}, base64 {len(encoded)}")
    for row in range(0, ROWS, 3):
        print("".join("#" if bits[(row * COLS + c) >> 3] >> ((row * COLS + c) & 7) & 1 else "." for c in range(0, COLS, 2)))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
