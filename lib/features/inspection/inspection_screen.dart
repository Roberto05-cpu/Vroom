import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/pick_image.dart';
import '../../core/widgets/signature_pad.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/vehicle_painter.dart';
import '../../providers.dart';

class InspectionScreen extends ConsumerStatefulWidget {
  const InspectionScreen({super.key, required this.bookingId, required this.kind});
  final int bookingId;
  final String kind;
  @override
  ConsumerState<InspectionScreen> createState() => _InspectionScreenState();
}

class _InspectionScreenState extends ConsumerState<InspectionScreen> {
  static const slots = ['Avant', 'Arrière', 'Côté gauche', 'Côté droit', 'Intérieur', 'Compteur'];
  final Map<String, Uint8List> _photos = {};
  final _sig = SignatureController();
  final _notes = TextEditingController();
  String _gps = 'Douala';
  bool _saving = false;

  @override
  void dispose() {
    _sig.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final me = ref.read(currentProfileProvider).valueOrNull;
    if (me == null) return;
    if (_photos.length < 3) {
      toast(context, 'Prenez au moins 3 photos.', error: true);
      return;
    }
    if (_sig.isEmpty) {
      toast(context, 'Signature requise.', error: true);
      return;
    }
    setState(() => _saving = true);
    await ref.read(inspectionRepoProvider).save(
          bookingId: widget.bookingId,
          actorId: me.id,
          kind: widget.kind,
          photos: _photos,
          signatureJson: _sig.toJson(),
          notes: _notes.text.trim(),
          gpsLabel: _gps,
        );
    if (!mounted) return;
    toast(context, 'État des lieux signé et horodaté (SHA-256).');
    context.go('/booking/${widget.bookingId}');
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(bookingProvider(widget.bookingId)).valueOrNull;
    final color = b == null ? C.muted : Color(b.vehicle.bodyColor);
    final category = b?.vehicle.category ?? 'sedan';
    final cols = MediaQuery.sizeOf(context).width < 600 ? 2 : 3;

    return SingleChildScrollView(
      child: PageWidth(
        max: 860,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('ÉTAT DES LIEUX', widget.kind == 'before' ? 'Départ' : 'Retour',
                sub: 'Photographiez chaque zone en suivant le masque. Au moins 3 photos, puis signez.'),
            const SizedBox(height: 22),
            GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                for (final s in slots)
                  GestureDetector(
                    onTap: () async {
                      final bytes = await pickImageBytes(context);
                      if (bytes != null) setState(() => _photos[s] = bytes);
                    },
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          decoration: BoxDecoration(color: C.white, border: Border.all(color: _photos.containsKey(s) ? C.ink : C.line, width: _photos.containsKey(s) ? 1.6 : 1), borderRadius: BorderRadius.circular(18)),
                          child: Stack(fit: StackFit.expand, children: [
                            if (_photos.containsKey(s))
                              Image.memory(_photos[s]!, fit: BoxFit.cover)
                            else
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: CustomPaint(painter: VehiclePainter(category: category, color: color.withAlpha(90), outline: true)),
                              ),
                            Positioned(
                              left: 10,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: C.white.withAlpha(230), borderRadius: BorderRadius.circular(100)),
                                child: Text(s, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                              ),
                            ),
                            if (!_photos.containsKey(s)) const Center(child: Icon(Icons.add_a_photo_outlined, color: C.muted)),
                          ]),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(controller: _notes, maxLines: 2, decoration: dec('Observations (rayures, niveau carburant…)')),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final c in const ['Douala', 'Yaoundé', 'Autre'])
                ChoiceChip(label: Text('Lieu : $c'), selected: _gps == c, showCheckmark: false, selectedColor: C.ink, labelStyle: TextStyle(color: _gps == c ? Colors.white : C.ink), onSelected: (_) => setState(() => _gps = c)),
            ]),
            const SizedBox(height: 20),
            Text('SIGNATURE ÉLECTRONIQUE', style: T.caption),
            const SizedBox(height: 8),
            SignaturePad(controller: _sig),
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _sig.clear, child: const Text('Effacer', style: TextStyle(color: C.ink)))),
            const SizedBox(height: 8),
            PillButton(label: 'Signer et enregistrer', accent: true, loading: _saving, onPressed: _save),
            const SizedBox(height: 8),
            Text('L\'empreinte SHA-256 de la signature, des photos et de l\'horodatage est stockée localement comme preuve d\'intégrité.', style: T.small.copyWith(fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
