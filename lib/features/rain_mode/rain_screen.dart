import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/vehicle_card.dart';
import '../../data/db/app_database.dart';
import '../../providers.dart';

class RainScreen extends ConsumerStatefulWidget {
  const RainScreen({super.key});
  @override
  ConsumerState<RainScreen> createState() => _RainScreenState();
}

class _RainScreenState extends ConsumerState<RainScreen> {
  static const items = [
    'Pneus avec sculptures en bon état (≥ 3 mm)',
    'Essuie-glaces et lave-glace testés',
    'Roue de secours gonflée + cric + clé en croix',
    'Câble de remorquage et sangle',
    'Niveau de carburant ≥ 3/4 avant départ de piste',
    'Feux, antibrouillards et clignotants vérifiés',
    'Documents du véhicule en pochette étanche',
    'Téléphone chargé + numéro du loueur enregistré',
  ];
  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    final vehicles =
        (ref.watch(vehiclesProvider).valueOrNull ?? const <Vehicle>[])
            .where((v) => v.rainReady)
            .toList();
    final m = DateTime.now().month;
    final rainy = m >= 3 && m <= 10;
    final wide = isWide(context);

    return SingleChildScrollView(
      child: PageWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle(
                'MODE ROUTE DES PLUIES', 'Roulez serein, même sous l\'averse.',
                sub:
                    'Les routes se dégradent en saison des pluies. Choisissez un véhicule adapté et préparez-le avec cette checklist.'),
            const SizedBox(height: 20),
            Wrap(spacing: 10, runSpacing: 10, children: [
              Tag(rainy ? 'Saison des pluies en cours' : 'Saison sèche',
                  color: rainy ? C.accent : C.ok, filled: true),
              const Tag('Alerte météo : simulation (aucune API)',
                  color: C.muted),
            ]),
            const SizedBox(height: 20),
            if (rainy)
              Card2(
                child: Row(children: [
                  const Icon(Icons.thunderstorm_outlined,
                      size: 30, color: C.accent),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Text(
                          'Démo : orages probables sur l\'axe Douala – Yaoundé cet après-midi. Prévoyez du temps supplémentaire et évitez les pistes non bitumées après 17 h.',
                          style: T.body)),
                ]),
              ),
            const SizedBox(height: 28),
            Text('CHECKLIST · ${_done.length}/${items.length}',
                style: T.caption),
            const SizedBox(height: 10),
            ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                    value: _done.length / items.length,
                    minHeight: 6,
                    color: C.accent,
                    backgroundColor: C.line)),
            const SizedBox(height: 10),
            Card2(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              child: Column(children: [
                for (var i = 0; i < items.length; i++)
                  CheckboxListTile(
                    value: _done.contains(i),
                    activeColor: C.ink,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(items[i],
                        style: T.body.copyWith(
                            fontSize: 14,
                            decoration: _done.contains(i)
                                ? TextDecoration.lineThrough
                                : null)),
                    onChanged: (v) => setState(
                        () => v == true ? _done.add(i) : _done.remove(i)),
                  ),
              ]),
            ),
            const SizedBox(height: 36),
            Text('VÉHICULES RECOMMANDÉS (${vehicles.length})',
                style: T.caption),
            const SizedBox(height: 14),
            Wrap(spacing: 16, runSpacing: 16, children: [
              for (final v in vehicles)
                SizedBox(
                    width: wide ? 360 : double.infinity,
                    height: 330,
                    child: VehicleCard(v: v, heroPrefix: 'rain')),
            ]),
          ]),
        ),
      ),
    );
  }
}
