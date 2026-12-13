import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../providers.dart';

class DriversScreen extends ConsumerWidget {
  const DriversScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(driversProvider).valueOrNull ?? const <Driver>[];
    final wide = isWide(context);
    return SingleChildScrollView(
      child: PageWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('VROOM CHAUFFEUR+', 'Chauffeurs vérifiés',
                sub: 'Le self-drive est souvent déconseillé : réservez un chauffeur dont le permis et l\'identité ont été contrôlés (validation admin, simulation du contrôle Ministère des Transports).'),
            const SizedBox(height: 28),
            Wrap(spacing: 16, runSpacing: 16, children: [
              for (final d in list)
                SizedBox(
                  width: wide ? 380 : double.infinity,
                  child: Card2(
                    child: Row(children: [
                      CircleAvatar(radius: 26, backgroundColor: C.ink, child: Text(d.fullName[0], style: const TextStyle(color: Colors.white, fontSize: 18))),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.fullName, style: T.title),
                          Text('${d.city} · permis ${d.licenseNo}', style: T.small.copyWith(fontSize: 12)),
                          const SizedBox(height: 6),
                          Row(children: [
                            Stars(d.ratingAvg, size: 14),
                            const SizedBox(width: 6),
                            Text(d.ratingCount == 0 ? 'Pas encore noté' : '${d.ratingAvg.toStringAsFixed(1)} (${d.ratingCount})', style: T.small.copyWith(fontSize: 12)),
                          ]),
                          const SizedBox(height: 8),
                          Wrap(spacing: 6, children: [
                            Tag(d.verificationStatus == 'verified' ? 'Vérifié' : d.verificationStatus == 'pending' ? 'En vérification' : 'Rejeté', color: statusColor(d.verificationStatus), filled: d.verificationStatus == 'verified'),
                            Tag('${xaf(d.pricePerDay)}/j'),
                          ]),
                        ]),
                      ),
                    ]),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}
