import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/db/app_database.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'floating_vehicle.dart';
import 'ui.dart';

class VehicleCard extends StatelessWidget {
  const VehicleCard({super.key, required this.v, this.heroPrefix = 'veh'});
  final Vehicle v;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.push('/vehicle/${v.id}'),
        child: Container(
          decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFF7F6F3), borderRadius: BorderRadius.circular(18)),
                child: Stack(children: [
                  Positioned(top: 10, left: 12, child: PriceTagInline(xaf(v.pricePerDay))),
                  if (v.rainReady) const Positioned(top: 10, right: 10, child: Tag('Pluies', color: C.ok)),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: FloatingVehicle(category: v.category, color: Color(v.bodyColor), width: 240, photo: v.photo, assetSeed: v.id, heroTag: '$heroPrefix-${v.id}'),
                    ),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${v.brand} ${v.model}', style: T.title),
                const SizedBox(height: 3),
                Text('${categoryLabels[v.category]} · ${v.city} · ${v.seats} places · ${v.transmission}', style: T.small.copyWith(fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class PriceTagInline extends StatelessWidget {
  const PriceTagInline(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(100)),
      child: Text('$text/j', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }
}
