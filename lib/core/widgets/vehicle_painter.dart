import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class _Spec {
  final List<Offset> body;
  final List<List<Offset>> windows;
  final List<double> wheelX;
  final double wheelR;
  final double doorX;
  const _Spec(this.body, this.windows, this.wheelX, this.wheelR, this.doorX);
}

const _specs = <String, _Spec>{
  'city': _Spec(
    [Offset(44, 118), Offset(38, 94), Offset(52, 86), Offset(116, 82), Offset(138, 54), Offset(226, 52), Offset(280, 84), Offset(346, 92), Offset(362, 108), Offset(358, 120)],
    [
      [Offset(128, 82), Offset(146, 62), Offset(214, 60), Offset(214, 82)],
      [Offset(222, 82), Offset(222, 60), Offset(240, 60), Offset(268, 82)],
    ],
    [108, 296],
    23,
    218,
  ),
  'sedan': _Spec(
    [Offset(22, 118), Offset(16, 96), Offset(32, 88), Offset(116, 84), Offset(152, 57), Offset(238, 53), Offset(294, 84), Offset(368, 92), Offset(386, 108), Offset(382, 120)],
    [
      [Offset(144, 84), Offset(166, 63), Offset(214, 61), Offset(214, 84)],
      [Offset(222, 84), Offset(222, 61), Offset(240, 61), Offset(280, 84)],
    ],
    [102, 304],
    25,
    218,
  ),
  'suv': _Spec(
    [Offset(20, 120), Offset(14, 86), Offset(28, 78), Offset(72, 76), Offset(80, 50), Offset(272, 48), Offset(304, 78), Offset(366, 88), Offset(386, 106), Offset(382, 122)],
    [
      [Offset(80, 76), Offset(88, 58), Offset(188, 56), Offset(188, 76)],
      [Offset(196, 76), Offset(196, 56), Offset(262, 56), Offset(290, 76)],
    ],
    [100, 306],
    27,
    192,
  ),
  'pickup': _Spec(
    [Offset(16, 120), Offset(12, 88), Offset(152, 88), Offset(162, 52), Offset(262, 50), Offset(302, 86), Offset(368, 94), Offset(386, 108), Offset(382, 122)],
    [
      [Offset(168, 86), Offset(174, 60), Offset(210, 59), Offset(210, 86)],
      [Offset(218, 86), Offset(218, 59), Offset(254, 58), Offset(286, 86)],
    ],
    [94, 312],
    27,
    214,
  ),
  'van': _Spec(
    [Offset(16, 120), Offset(12, 56), Offset(34, 44), Offset(304, 44), Offset(336, 72), Offset(372, 88), Offset(386, 108), Offset(382, 122)],
    [
      [Offset(28, 58), Offset(28, 82), Offset(88, 82), Offset(88, 58)],
      [Offset(96, 58), Offset(96, 82), Offset(156, 82), Offset(156, 58)],
      [Offset(164, 58), Offset(164, 82), Offset(224, 82), Offset(224, 58)],
      [Offset(236, 56), Offset(236, 82), Offset(326, 82), Offset(302, 56)],
    ],
    [96, 312],
    26,
    160,
  ),
};

/// Silhouettes vectorielles de véhicules (aucun asset externe, fonctionne hors-ligne).
class VehiclePainter extends CustomPainter {
  VehiclePainter({required this.category, required this.color, this.outline = false});
  final String category;
  final Color color;
  final bool outline;

  static const double w = 400;
  static const double h = 160;

  Path _round(List<Offset> p, double r) {
    final path = Path();
    final n = p.length;
    for (var i = 0; i < n; i++) {
      final prev = p[(i - 1 + n) % n];
      final cur = p[i];
      final next = p[(i + 1) % n];
      final d1 = (cur - prev).distance;
      final d2 = (next - cur).distance;
      final rr = math.min(r, math.min(d1, d2) / 2);
      final a = cur + (prev - cur) / d1 * rr;
      final b = cur + (next - cur) / d2 * rr;
      if (i == 0) {
        path.moveTo(a.dx, a.dy);
      } else {
        path.lineTo(a.dx, a.dy);
      }
      path.quadraticBezierTo(cur.dx, cur.dy, b.dx, b.dy);
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / w, size.height / h);
    canvas.save();
    canvas.translate((size.width - w * s) / 2, (size.height - h * s) / 2);
    canvas.scale(s);

    final spec = _specs[category] ?? _specs['sedan']!;
    final bodyPath = _round(spec.body, 14);

    if (outline) {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color;
      canvas.drawPath(bodyPath, stroke);
      for (final win in spec.windows) {
        canvas.drawPath(_round(win, 3), stroke);
      }
      for (final x in spec.wheelX) {
        canvas.drawCircle(Offset(x, 118), spec.wheelR, stroke);
      }
      canvas.restore();
      return;
    }

    // Carrosserie
    final light = Color.lerp(color, Colors.white, 0.28)!;
    final dark = Color.lerp(color, Colors.black, 0.35)!;
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [light, color])
            .createShader(const Rect.fromLTWH(0, 40, w, 90)),
    );
    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawRect(const Rect.fromLTWH(0, 106, w, 30), Paint()..color = dark.withAlpha(110));
    canvas.restore();

    // Vitres
    final glass = Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3B4A5A), Color(0xFF151C24)])
          .createShader(const Rect.fromLTWH(0, 40, w, 50));
    for (final win in spec.windows) {
      canvas.drawPath(_round(win, 4), glass);
    }

    // Ligne de portière + poignée
    final doorPaint = Paint()
      ..color = dark.withAlpha(120)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(spec.doorX, 60), Offset(spec.doorX, 112), doorPaint);
    canvas.drawLine(Offset(spec.doorX + 10, 92), Offset(spec.doorX + 26, 92), doorPaint..strokeWidth = 2.2);

    // Feux
    final front = spec.body[spec.body.length - 2];
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(front.dx - 14, front.dy + 2, 12, 7), const Radius.circular(3)),
      Paint()..color = const Color(0xFFFFF3C4),
    );
    final rear = spec.body[1];
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(rear.dx + 1, rear.dy + 4, 7, 12), const Radius.circular(3)),
      Paint()..color = const Color(0xFFD62B2B),
    );

    // Roues
    for (final x in spec.wheelX) {
      final c = Offset(x, 118);
      canvas.drawCircle(c, spec.wheelR + 6, Paint()..color = const Color(0xFF141414));
      canvas.drawCircle(c, spec.wheelR, Paint()..color = const Color(0xFF222222));
      canvas.drawCircle(c, spec.wheelR * 0.62, Paint()..color = const Color(0xFFCBCED3));
      final sp = Paint()
        ..color = const Color(0xFF8A8E95)
        ..strokeWidth = 2;
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5;
        canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * spec.wheelR * 0.6, sp);
      }
      canvas.drawCircle(c, spec.wheelR * 0.2, Paint()..color = const Color(0xFF5C6068));
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant VehiclePainter old) =>
      old.category != category || old.color != color || old.outline != outline;
}
