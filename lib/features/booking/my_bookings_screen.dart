import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/floating_vehicle.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';

class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    if (me == null) return const SizedBox();
    final list = ref.watch(clientBookingsProvider(me.id)).valueOrNull ?? const <BookingView>[];
    return SingleChildScrollView(
      child: PageWidth(
        max: 900,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('MES LOCATIONS', 'Réservations'),
            const SizedBox(height: 24),
            if (list.isEmpty)
              Card2(child: Text('Aucune réservation pour le moment. Parcourez Le Rail pour commencer.', style: T.small)),
            for (final b in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card2(
                  onTap: () => context.go('/booking/${b.booking.id}'),
                  child: Row(children: [
                    SizedBox(
                      width: 120,
                      child: FloatingVehicle(category: b.vehicle.category, color: Color(b.vehicle.bodyColor), width: 110, floating: false, assetSeed: b.vehicle.id),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${b.vehicle.brand} ${b.vehicle.model}', style: T.title),
                        const SizedBox(height: 3),
                        Text('${fmtDate(b.booking.startDate)} → ${fmtDate(b.booking.endDate)} · ${xaf(b.booking.amount)}', style: T.small),
                        const SizedBox(height: 8),
                        Tag(statusLabel(b.booking.status), color: statusColor(b.booking.status)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
