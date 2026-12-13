import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';
import '../booking/attestation.dart';

class CheckpointsScreen extends ConsumerStatefulWidget {
  const CheckpointsScreen({super.key});
  @override
  ConsumerState<CheckpointsScreen> createState() => _CheckpointsScreenState();
}

class _CheckpointsScreenState extends ConsumerState<CheckpointsScreen> {
  final _map = MapController();
  Checkpoint? _sel;
  final Set<int> _docs = {};
  static const _docList = ['CNI ou passeport', 'Permis de conduire', 'Carte grise du véhicule', 'Attestation d\'assurance', 'Visite technique', 'Attestation Vroom (QR)'];

  static const _icons = {
    'police': Icons.local_police_outlined,
    'gendarmerie': Icons.shield_outlined,
    'peage': Icons.toll_outlined,
    'douane': Icons.inventory_2_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final cps = ref.watch(checkpointsProvider).valueOrNull ?? const <Checkpoint>[];
    final me = ref.watch(currentProfileProvider).valueOrNull;
    final mine = me == null
        ? const <BookingView>[]
        : (ref.watch(clientBookingsProvider(me.id)).valueOrNull ?? const <BookingView>[])
            .where((b) => b.booking.status == 'confirmed' || b.booking.status == 'active')
            .toList();

    final map = ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 420,
        child: FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: const LatLng(4.0511, 9.7679),
            initialZoom: 11,
            backgroundColor: const Color(0xFFE9E7E1),
          ),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'cm.mobilo.app'),
            MarkerLayer(markers: [
              for (final c in cps)
                Marker(
                  point: LatLng(c.latitude, c.longitude),
                  width: 44,
                  height: 44,
                  child: GestureDetector(
                    onTap: () => setState(() => _sel = c),
                    child: Container(
                      decoration: BoxDecoration(color: _sel?.id == c.id ? C.accent : C.ink, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                      child: Icon(_icons[c.type] ?? Icons.place_outlined, color: Colors.white, size: 20),
                    ),
                  ),
                ),
            ]),
          ],
        ),
      ),
    );

    return SingleChildScrollView(
      child: PageWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('VROOM CHECKPOINTS', 'Contrôles routiers, sans stress.',
                sub: 'Points de contrôle de démonstration saisis par l\'admin. Les tuiles OpenStreetMap nécessitent une connexion ; les marqueurs, eux, sont locaux.'),
            const SizedBox(height: 20),
            Wrap(spacing: 8, children: [
              ActionChip(label: const Text('Douala'), onPressed: () => _map.move(const LatLng(4.0511, 9.7679), 11)),
              ActionChip(label: const Text('Yaoundé'), onPressed: () => _map.move(const LatLng(3.8480, 11.5021), 11)),
            ]),
            const SizedBox(height: 12),
            map,
            const SizedBox(height: 16),
            if (_sel != null)
              Card2(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_sel!.name, style: T.title),
                  const SizedBox(height: 4),
                  Text('Type : ${_sel!.type} · source : ${_sel!.source}', style: T.small),
                  const SizedBox(height: 8),
                  Text('Documents demandés : ${_sel!.requiredDocs}', style: T.body.copyWith(fontSize: 14)),
                ]),
              ),
            const SizedBox(height: 24),
            Text('MES DOCUMENTS PRÊTS · ${_docs.length}/${_docList.length}', style: T.caption),
            const SizedBox(height: 10),
            Card2(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              child: Column(children: [
                for (var i = 0; i < _docList.length; i++)
                  CheckboxListTile(
                    value: _docs.contains(i),
                    activeColor: C.ink,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(_docList[i], style: T.body.copyWith(fontSize: 14)),
                    onChanged: (v) => setState(() => v == true ? _docs.add(i) : _docs.remove(i)),
                  ),
              ]),
            ),
            const SizedBox(height: 24),
            Text('ATTESTATIONS NUMÉRIQUES', style: T.caption),
            const SizedBox(height: 10),
            if (mine.isEmpty) Card2(child: Text('Aucune location confirmée ou en cours. L\'attestation PDF + QR est disponible dès qu\'une réservation est payée.', style: T.small)),
            for (final b in mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card2(
                  child: Row(children: [
                    Expanded(child: Text('#${b.booking.id} · ${b.vehicle.brand} ${b.vehicle.model} (${b.vehicle.plate})', style: T.title.copyWith(fontSize: 15))),
                    PillButton(label: 'PDF + QR', expand: false, icon: Icons.picture_as_pdf_outlined, onPressed: () => printAttestation(b)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
