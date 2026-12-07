import "dart:convert";
import "dart:math" as math;
import "dart:typed_data";

import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

import "land_mask.g.dart";

/// Titik penanda di globe (lintang, bujur dalam derajat).
class GlobeMarker {
  final double lat;
  final double lon;
  final double size;

  const GlobeMarker(this.lat, this.lon, this.size);
}

/// Globe titik-titik berputar, padanan `createGlobe` (cobe 0.6.3) di landing web.
///
/// Parameter mengikuti web: 4000 sampel peta, `phi` awal 1.8 bertambah 0.008
/// per frame (60 fps), `theta` -0.1, warna dasar/marker/glow yang sama.
class DottedGlobe extends StatefulWidget {
  final List<GlobeMarker> markers;

  const DottedGlobe({super.key, this.markers = const []});

  @override
  State<DottedGlobe> createState() => _DottedGlobeState();
}

class _DottedGlobeState extends State<DottedGlobe> with SingleTickerProviderStateMixin {
  static const double _initialPhi = 1.8;
  static const double _phiPerSecond = 0.008 * 60;

  late final Ticker _ticker = createTicker(_onTick);
  final ValueNotifier<double> _phi = ValueNotifier(_initialPhi);
  Duration _last = Duration.zero;
  ScrollPosition? _position;

  void _onTick(Duration elapsed) {
    final delta = (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    _phi.value += delta * _phiPerSecond;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_syncTicker);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_syncTicker);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncTicker());
  }

  /// Animasi hanya berjalan saat globe terlihat dan animasi sistem aktif.
  void _syncTicker() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final animate = rect.overlaps(screen) && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!animate && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_syncTicker);
    _ticker.dispose();
    _phi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _GlobePainter(phi: _phi, markers: widget.markers),
        size: Size.infinite,
      ),
    );
  }
}

class _GlobePainter extends CustomPainter {
  final ValueNotifier<double> phi;
  final List<GlobeMarker> markers;

  _GlobePainter({required this.phi, required this.markers}) : super(repaint: phi);

  static const double _theta = -0.1;
  static const int _samples = 4000;
  static const _baseColor = Color.fromRGBO(51, 64, 51, 1); // [0.2, 0.25, 0.2]
  static const _markerColor = Color.fromRGBO(51, 230, 128, 1); // [0.2, 0.9, 0.5]
  static const _glowColor = Color.fromRGBO(26, 77, 51, 1); // [0.1, 0.3, 0.2]
  static const _dotColor = Color(0xFFD8E6D8);

  /// Vektor satuan (x, y, z) titik sampel yang jatuh di daratan, dihitung sekali.
  static final Float32List _land = _buildLandPoints();

  static Float32List _buildLandPoints() {
    final mask = base64.decode(landMaskBase64);
    bool isLand(double lat, double lon) {
      final row = ((90 - lat) / landMaskStep).floor().clamp(0, landMaskRows - 1);
      final col = ((lon + 180) / landMaskStep).floor().clamp(0, landMaskCols - 1);
      final index = row * landMaskCols + col;
      return (mask[index >> 3] >> (index & 7)) & 1 == 1;
    }

    final points = <double>[];
    final golden = math.pi * (3 - math.sqrt(5));
    for (var i = 0; i < _samples; i++) {
      final y = 1 - (i + 0.5) * 2 / _samples;
      final lat = math.asin(y) * 180 / math.pi;
      var lon = (i * golden) % (2 * math.pi) * 180 / math.pi - 180;
      if (lon < -180) lon += 360;
      if (isLand(lat, lon)) points.addAll(_unit(lat, lon));
    }
    return Float32List.fromList(points);
  }

  /// Konversi lintang/bujur ke vektor satuan dengan konvensi cobe.
  static List<double> _unit(double lat, double lon) {
    final t = lat * math.pi / 180;
    final p = lon * math.pi / 180 - math.pi;
    final r = math.cos(t);
    return [-r * math.cos(p), math.sin(t), r * math.sin(p)];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.4;
    final cosPhi = math.cos(phi.value), sinPhi = math.sin(phi.value);
    final cosTheta = math.cos(_theta), sinTheta = math.sin(_theta);

    // Rotasi terhadap sumbu Y (phi) lalu sumbu X (theta); z > 0 menghadap layar.
    (double, double, double) rotate(double x, double y, double z) {
      final x1 = x * cosPhi + z * sinPhi;
      final z1 = -x * sinPhi + z * cosPhi;
      final y2 = y * cosTheta - z1 * sinTheta;
      final z2 = y * sinTheta + z1 * cosTheta;
      return (x1, y2, z2);
    }

    // Glow tipis di sekeliling bola.
    canvas.drawCircle(
      center,
      radius * 1.25,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _glowColor.withValues(alpha: 0),
            _glowColor.withValues(alpha: 0.55),
            _glowColor.withValues(alpha: 0),
          ],
          stops: const [0.78, 0.81, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.25)),
    );

    // Badan bola gelap (dark: 1) dengan sedikit pencahayaan dari depan.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.3),
          colors: [Color.lerp(_baseColor, Colors.black, 0.55)!, Color.lerp(_baseColor, Colors.black, 0.92)!],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Titik daratan; makin menghadap depan makin terang (diffuse 1.2).
    final dot = Paint()..isAntiAlias = true;
    final dotRadius = math.max(0.8, radius * 0.0085);
    for (var i = 0; i < _land.length; i += 3) {
      final (x, y, z) = rotate(_land[i], _land[i + 1], _land[i + 2]);
      if (z <= 0) continue;
      dot.color = _dotColor.withValues(alpha: 0.15 + 0.85 * math.pow(z, 1.2));
      canvas.drawCircle(center + Offset(x * radius, -y * radius), dotRadius, dot);
    }

    final marker = Paint()..color = _markerColor;
    for (final m in markers) {
      final v = _unit(m.lat, m.lon);
      final (x, y, z) = rotate(v[0], v[1], v[2]);
      if (z <= 0) continue;
      canvas.drawCircle(center + Offset(x * radius, -y * radius), m.size * radius * 0.5, marker);
    }
  }

  @override
  bool shouldRepaint(_GlobePainter oldDelegate) => oldDelegate.markers != markers;
}
