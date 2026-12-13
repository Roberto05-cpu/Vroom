import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'vehicle_painter.dart';

/// Véhicule « flottant » avec ombre douce et inclinaison interactive
/// (survol souris sur le Web, glissement du doigt sur Android).
class FloatingVehicle extends StatefulWidget {
  const FloatingVehicle({
    super.key,
    required this.category,
    required this.color,
    this.width = 360,
    this.interactive = false,
    this.floating = true,
    this.photo,
    this.assetSeed = 0,
    this.heroTag,
  });

  final String category;
  final Color color;
  final double width;
  final bool interactive;
  final bool floating;
  final Uint8List? photo;
  final int assetSeed;
  final String? heroTag;

  @override
  State<FloatingVehicle> createState() => _FloatingVehicleState();
}

class _FloatingVehicleState extends State<FloatingVehicle> with SingleTickerProviderStateMixin {
  static const _vehicleImages = [
    'assets/images/berline_1.jpg',
    'assets/images/berline_2.jpg',
    'assets/images/berline_3.jpg',
    'assets/images/berline_4.jpg',
    'assets/images/berline_5.jpg',
    'assets/images/bercon_1.jpg',
    'assets/images/bercon_2.jpg',
    'assets/images/bercon_3.jpg',
    'assets/images/bercon_4.jpg',
    'assets/images/bercon_5.jpg',
    'assets/images/mini_1.jpg',
    'assets/images/mini_2.jpg',
    'assets/images/mini_3.jpg',
    'assets/images/mini_4.jpg',
    'assets/images/mini_5.jpg',
    'assets/images/suv_1.jpg',
    'assets/images/suv_2.jpg',
    'assets/images/suv_3.jpg',
    'assets/images/suv_4.jpg',
    'assets/images/suv_5.jpg',
  ];

  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
  Offset _tilt = Offset.zero;

  @override
  void initState() {
    super.initState();
    if (widget.floating) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _setTilt(Offset local, Size size) {
    setState(() {
      _tilt = Offset(
        ((local.dx / size.width) * 2 - 1).clamp(-1.0, 1.0),
        ((local.dy / size.height) * 2 - 1).clamp(-1.0, 1.0),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w * VehiclePainter.h / VehiclePainter.w;

    final imageIndex = widget.assetSeed.abs() % _vehicleImages.length;
    Widget car = ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: widget.photo != null
          ? Image.memory(widget.photo!, width: w, height: h * 1.1, fit: BoxFit.cover)
          : Image.asset(_vehicleImages[imageIndex], width: w, height: h * 1.1, fit: BoxFit.cover),
    );

    final body = AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        final dy = widget.floating ? -6 * t : 0.0;
        final shadowScale = 1 - 0.12 * t;
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(_tilt.dx * 0.28)
          ..rotateX(-_tilt.dy * 0.08);
        return SizedBox(
          width: w,
          height: h + 26,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                bottom: 0,
                child: Transform.scale(
                  scale: shadowScale,
                  child: Container(
                    width: w * 0.74,
                    height: 12,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: const [BoxShadow(color: Color(0x30000000), blurRadius: 22, spreadRadius: 2)],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 6 + dy,
                child: Transform(alignment: Alignment.center, transform: m, child: car),
              ),
            ],
          ),
        );
      },
    );

    Widget out = body;
    if (widget.interactive) {
      out = MouseRegion(
        onHover: (e) => _setTilt(e.localPosition, Size(w, h)),
        onExit: (_) => setState(() => _tilt = Offset.zero),
        child: GestureDetector(
          onPanUpdate: (d) => _setTilt(d.localPosition, Size(w, h)),
          onPanEnd: (_) => setState(() => _tilt = Offset.zero),
          child: body,
        ),
      );
    }
    if (widget.heroTag != null) {
      out = Hero(tag: widget.heroTag!, child: out);
    }
    return out;
  }
}

double clampd(double v, double a, double b) => math.max(a, math.min(b, v));
