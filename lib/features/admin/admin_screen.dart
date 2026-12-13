import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});
  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _tab = 0;
  static const _tabs = ['KYC', 'Litiges', 'Chauffeurs', 'Checkpoints', 'Journal d\'audit'];

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    if (me == null) return const SizedBox();
    if (me.role != 'admin') return const Center(child: Text('Espace réservé aux administrateurs.'));
    return SingleChildScrollView(
      child: PageWidth(
        max: 1000,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('ADMINISTRATION', 'Back-office local'),
            const SizedBox(height: 18),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < _tabs.length; i++)
                ChoiceChip(
                  label: Text(_tabs[i]),
                  selected: _tab == i,
                  showCheckmark: false,
                  selectedColor: C.ink,
                  backgroundColor: C.white,
                  labelStyle: TextStyle(color: _tab == i ? Colors.white : C.ink),
                  onSelected: (_) => setState(() => _tab = i),
                ),
            ]),
            const SizedBox(height: 20),
            if (_tab == 0) _kyc(me),
            if (_tab == 1) _disputes(me),
            if (_tab == 2) _drivers(me),
            if (_tab == 3) _checkpoints(me),
            if (_tab == 4) _audit(),
          ]),
        ),
      ),
    );
  }

  Widget _img(dynamic bytes, String label) => Expanded(
        child: Column(children: [
          AspectRatio(
            aspectRatio: 1.2,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: bytes == null ? Container(color: C.line) : Image.memory(bytes, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: T.small.copyWith(fontSize: 11)),
        ]),
      );

  Widget _kyc(Profile admin) {
    final all = ref.watch(profilesProvider).valueOrNull ?? const <Profile>[];
    final pending = all.where((p) => p.kycStatus == 'pending').toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('EN ATTENTE (${pending.length})', style: T.caption),
      const SizedBox(height: 10),
      if (pending.isEmpty) Card2(child: Text('Aucun KYC à valider.', style: T.small)),
      for (final p in pending)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p.fullName} · ${p.phone}', style: T.title),
              if (p.kycReport.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Analyse automatique : ${p.kycReport}', style: T.small.copyWith(color: C.ink)),
              ],
              const SizedBox(height: 12),
              Row(children: [_img(p.cniImage, 'CNI'), const SizedBox(width: 8), _img(p.licenseImage, 'Permis'), const SizedBox(width: 8), _img(p.selfieImage, 'Selfie')]),
              const SizedBox(height: 12),
              Wrap(spacing: 10, children: [
                PillButton(label: 'Approuver', expand: false, onPressed: () => ref.read(profileRepoProvider).decideKyc(admin.id, p.id, true)),
                PillButton(label: 'Rejeter', expand: false, outlined: true, onPressed: () => ref.read(profileRepoProvider).decideKyc(admin.id, p.id, false)),
              ]),
            ]),
          ),
        ),
      const SizedBox(height: 16),
      Text('TOUS LES UTILISATEURS', style: T.caption),
      const SizedBox(height: 10),
      for (final p in all)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card2(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Expanded(child: Text('${p.fullName} · ${p.role}', style: T.body.copyWith(fontSize: 14))),
              Text('score ${p.score}', style: T.small),
              const SizedBox(width: 10),
              Tag(p.kycStatus, color: statusColor(p.kycStatus)),
            ]),
          ),
        ),
    ]);
  }

  Widget _disputes(Profile admin) {
    final all = ref.watch(allBookingsProvider).valueOrNull ?? const <BookingView>[];
    final list = all.where((b) => b.booking.status == 'dispute').toList();
    if (list.isEmpty) return Card2(child: Text('Aucun litige ouvert.', style: T.small));
    return Column(children: [
      for (final b in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('#${b.booking.id} · ${b.vehicle.brand} ${b.vehicle.model} · ${b.client.fullName}', style: T.title),
              const SizedBox(height: 4),
              Text('Comparez les états des lieux dans la fiche de réservation, puis tranchez.', style: T.small),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 8, children: [
                PillButton(label: 'Restituer la caution', expand: false, onPressed: () => ref.read(bookingRepoProvider).resolveDispute(admin.id, b, releaseCaution: true)),
                PillButton(label: 'Retenir la caution', expand: false, outlined: true, onPressed: () => ref.read(bookingRepoProvider).resolveDispute(admin.id, b, releaseCaution: false)),
              ]),
            ]),
          ),
        ),
    ]);
  }

  Widget _drivers(Profile admin) {
    final list = ref.watch(driversProvider).valueOrNull ?? const <Driver>[];
    return Column(children: [
      for (final d in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card2(
            child: Row(children: [
              Expanded(child: Text('${d.fullName} · ${d.licenseNo}', style: T.title.copyWith(fontSize: 15))),
              Tag(d.verificationStatus, color: statusColor(d.verificationStatus)),
              const SizedBox(width: 8),
              TextButton(onPressed: () => ref.read(driverRepoProvider).setVerification(admin.id, d.id, 'verified'), child: const Text('Vérifier', style: TextStyle(color: C.ink))),
              TextButton(onPressed: () => ref.read(driverRepoProvider).setVerification(admin.id, d.id, 'rejected'), child: const Text('Rejeter', style: TextStyle(color: C.bad))),
            ]),
          ),
        ),
    ]);
  }

  Widget _checkpoints(Profile admin) {
    final list = ref.watch(checkpointsProvider).valueOrNull ?? const <Checkpoint>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PillButton(label: 'Ajouter un checkpoint', expand: false, icon: Icons.add_rounded, onPressed: () => _addCp(admin)),
      const SizedBox(height: 14),
      for (final c in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card2(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              Expanded(child: Text('${c.name}  (${c.latitude.toStringAsFixed(3)}, ${c.longitude.toStringAsFixed(3)})', style: T.body.copyWith(fontSize: 14))),
              Tag(c.type),
              IconButton(onPressed: () => ref.read(checkpointRepoProvider).delete(admin.id, c.id), icon: const Icon(Icons.delete_outline, color: C.bad)),
            ]),
          ),
        ),
    ]);
  }

  Future<void> _addCp(Profile admin) async {
    final name = TextEditingController();
    final lat = TextEditingController(text: '4.05');
    final lng = TextEditingController(text: '9.76');
    String type = 'police';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Nouveau checkpoint'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: dec('Nom')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: lat, decoration: dec('Latitude'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: lng, decoration: dec('Longitude'))),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                for (final t in const ['police', 'gendarmerie', 'peage', 'douane'])
                  ChoiceChip(label: Text(t), selected: type == t, onSelected: (_) => setS(() => type = t)),
              ]),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
            TextButton(
              onPressed: () async {
                final la = double.tryParse(lat.text.replaceAll(',', '.'));
                final lo = double.tryParse(lng.text.replaceAll(',', '.'));
                if (name.text.trim().isEmpty || la == null || lo == null) return;
                await ref.read(checkpointRepoProvider).add(admin.id, name.text.trim(), la, lo, type, 'CNI, Permis, Carte grise, Assurance');
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _audit() {
    final list = ref.watch(auditProvider).valueOrNull ?? const <AuditLog>[];
    return Column(children: [
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Card2(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              SizedBox(width: 86, child: Text(fmtDate(a.createdAt), style: T.small.copyWith(fontSize: 12))),
              Expanded(child: Text('${a.action} · ${a.entity}${a.entityId != null ? ' #${a.entityId}' : ''}${a.details.isNotEmpty ? ' · ${a.details}' : ''}', style: T.body.copyWith(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
    ]);
  }
}
