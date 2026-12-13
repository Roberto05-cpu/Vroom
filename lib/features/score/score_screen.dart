import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';

class ScoreScreen extends ConsumerWidget {
  const ScoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    if (me == null) return const SizedBox();
    final bd = ref.watch(scoreProvider(me.id)).valueOrNull;
    final total = bd?.total ?? me.score;
    final rule = ScoreRepository.cautionRule(total, 50000);

    return SingleChildScrollView(
      child: PageWidth(
        max: 820,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('VROOM SCORE v0', 'Votre score de confiance', sub: 'Algorithme simple et explicable, sur 100 points.'),
            const SizedBox(height: 24),
            Center(
              child: SizedBox(
                width: 220,
                height: 220,
                child: CustomPaint(
                  painter: _Gauge(total / 100),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$total', style: T.display.copyWith(fontSize: 64)),
                      const Text('/ 100', style: TextStyle(color: C.muted)),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (bd != null)
              for (final it in bd.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card2(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(it.label, style: T.title.copyWith(fontSize: 15))),
                        Text('${it.points} / ${it.max}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(value: it.max == 0 ? 0 : it.points / it.max, minHeight: 6, color: C.ink, backgroundColor: C.line),
                      ),
                      const SizedBox(height: 8),
                      Text(it.detail, style: T.small),
                    ]),
                  ),
                ),
            const SizedBox(height: 8),
            Card2(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('IMPACT SUR LA CAUTION (exemple : véhicule à 50 000 FCFA/j)', style: T.caption),
                const SizedBox(height: 10),
                Text('Avec votre score : ${xaf(rule.amount)} en ${rule.installments} échéance(s) max (−${rule.discountPct}%).', style: T.body),
                const SizedBox(height: 8),
                Text('≥ 80 : −60 % · 3 échéances   |   ≥ 60 : −40 % · 2   |   ≥ 40 : −20 % · 2   |   < 40 : plein tarif · 1', style: T.small),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Gauge extends CustomPainter {
  _Gauge(this.v);
  final double v;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = C.line;
    canvas.drawArc(r, -math.pi * 1.25, math.pi * 1.5, false, base);
    canvas.drawArc(r, -math.pi * 1.25, math.pi * 1.5 * v.clamp(0.0, 1.0), false, base..color = C.accent);
  }

  @override
  bool shouldRepaint(covariant _Gauge old) => old.v != v;
}
