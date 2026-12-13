import 'dart:convert';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SignatureController extends ChangeNotifier {
  final List<List<Offset>> strokes = [];
  bool get isEmpty => strokes.isEmpty;
  void start(Offset p) {
    strokes.add([p]);
    notifyListeners();
  }

  void add(Offset p) {
    if (strokes.isEmpty) return;
    strokes.last.add(p);
    notifyListeners();
  }

  void clear() {
    strokes.clear();
    notifyListeners();
  }

  String toJson() => jsonEncode(strokes
      .map((s) => s.map((p) => [double.parse(p.dx.toStringAsFixed(1)), double.parse(p.dy.toStringAsFixed(1))]).toList())
      .toList());
}

/// Pad de signature tactile (dessin au doigt / à la souris).
class SignaturePad extends StatelessWidget {
  const SignaturePad({super.key, required this.controller, this.height = 160});
  final SignatureController controller;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: height,
        decoration: BoxDecoration(color: C.white, border: Border.all(color: C.line), borderRadius: BorderRadius.circular(16)),
        child: GestureDetector(
          onPanStart: (d) => controller.start(d.localPosition),
          onPanUpdate: (d) => controller.add(d.localPosition),
          child: AnimatedBuilder(
            animation: controller,
            builder: (_, __) => CustomPaint(
              painter: _SigPainter(controller.strokes),
              child: controller.isEmpty
                  ? const Center(child: Text('Signez ici', style: TextStyle(color: C.muted)))
                  : const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

class _SigPainter extends CustomPainter {
  _SigPainter(this.strokes);
  final List<List<Offset>> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = C.ink
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 1.2, p);
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final o in s.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SigPainter old) => true;
}
