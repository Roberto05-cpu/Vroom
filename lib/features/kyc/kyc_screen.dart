import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/pick_image.dart';
import '../../core/widgets/ui.dart';
import '../../providers.dart';
import 'kyc_scanner.dart';

class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({super.key});
  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  Uint8List? _cni;
  Uint8List? _lic;
  Uint8List? _selfie;
  bool _busy = false;
  final Map<String, ScanResult> _scans = {};

  Future<void> _analyze(String kind, Uint8List b) async {
    final r = kind == 'Selfie' ? await scanSelfie(b) : await scanDocument(b);
    if (mounted) setState(() => _scans[kind] = r);
  }

  Widget _slot(String label, IconData icon, Uint8List? bytes, Uint8List? existing, void Function(Uint8List) set, bool locked) {
    final show = bytes ?? existing;
    return Expanded(
      child: GestureDetector(
        onTap: locked
            ? null
            : () async {
                final b = await pickImageBytes(context);
                if (b != null) {
                  setState(() => set(b));
                  _analyze(label, b);
                }
              },
        child: AspectRatio(
          aspectRatio: 1.1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              decoration: BoxDecoration(color: C.white, border: Border.all(color: show != null ? C.ink : C.line), borderRadius: BorderRadius.circular(18)),
              child: Stack(fit: StackFit.expand, children: [
                if (show != null) Image.memory(show, fit: BoxFit.cover),
                if (show == null) Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: C.muted, size: 30), const SizedBox(height: 8), const Text('Ajouter', style: TextStyle(color: C.muted, fontSize: 12))])),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: C.white.withAlpha(235), borderRadius: BorderRadius.circular(100)),
                    child: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    if (me == null) return const SizedBox();
    final locked = me.kycStatus == 'pending' || me.kycStatus == 'approved';
    final ready = (_cni ?? me.cniImage) != null && (_lic ?? me.licenseImage) != null && (_selfie ?? me.selfieImage) != null;
    final narrow = MediaQuery.sizeOf(context).width < 600;

    final slots = [
      _slot('CNI', Icons.badge_outlined, _cni, me.cniImage, (b) => _cni = b, locked),
      _slot('Permis', Icons.directions_car_outlined, _lic, me.licenseImage, (b) => _lic = b, locked),
      _slot('Selfie', Icons.face_outlined, _selfie, me.selfieImage, (b) => _selfie = b, locked),
    ];

    return SingleChildScrollView(
      child: PageWidth(
        max: 860,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('KYC', 'Vérifiez votre identité', sub: 'Simulation : vos pièces sont stockées localement puis validées manuellement par un administrateur.'),
            const SizedBox(height: 18),
            Tag(switch (me.kycStatus) {
              'approved' => 'Validé',
              'pending' => 'En attente de validation',
              'rejected' => 'Rejeté : renvoyez vos documents',
              _ => 'Non effectué',
            }, color: statusColor(me.kycStatus), filled: true),
            const SizedBox(height: 22),
            if (narrow) ...[
              Row(children: [slots[0], const SizedBox(width: 12), slots[1]]),
              const SizedBox(height: 12),
              Row(children: [slots[2], const SizedBox(width: 12), const Expanded(child: SizedBox())]),
            ] else
              Row(children: [slots[0], const SizedBox(width: 12), slots[1], const SizedBox(width: 12), slots[2]]),
            if (_scans.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card2(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ANALYSE AUTOMATIQUE (ML KIT, SUR L\'APPAREIL)', style: T.caption),
                  const SizedBox(height: 8),
                  for (final e in _scans.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Icon(e.value.ok(e.key) ? Icons.check_circle_outline : Icons.warning_amber_rounded, size: 18, color: e.value.ok(e.key) ? C.ok : C.warn),
                        const SizedBox(width: 8),
                        Expanded(child: Text(e.value.summary(e.key), style: T.small.copyWith(color: C.ink, fontSize: 13))),
                      ]),
                    ),
                  const SizedBox(height: 4),
                  Text('ML Kit détecte le texte et la présence d\'un visage ; il ne compare pas les visages. L\'administrateur confirme la correspondance.', style: T.small.copyWith(fontSize: 12)),
                ]),
              ),
            ],
            const SizedBox(height: 24),
            if (!locked)
              PillButton(
                label: 'Soumettre pour validation',
                accent: true,
                loading: _busy,
                onPressed: ready
                    ? () async {
                        setState(() => _busy = true);
                        await ref.read(profileRepoProvider).submitKyc(me.id, (_cni ?? me.cniImage)!, (_lic ?? me.licenseImage)!, (_selfie ?? me.selfieImage)!,
                            report: _scans.entries.map((e) => e.value.summary(e.key)).join(' | '));
                        if (mounted) {
                          setState(() => _busy = false);
                          toast(context, 'Documents envoyés. Connectez-vous en Admin pour valider.');
                        }
                      }
                    : null,
              ),
            const SizedBox(height: 10),
            Text('Astuce de démo : basculez sur le profil « Admin Vroom » (menu profil → se déconnecter) pour approuver ce KYC.', style: T.small.copyWith(fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
