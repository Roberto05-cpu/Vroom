import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/floating_vehicle.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';
import 'attestation.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.id});
  final int id;
  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  String _provider = 'MTN MoMo';
  final _phone = TextEditingController(text: '6');
  bool _paying = false;
  int _rating = 5;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pay(BookingView v, Caution c) async {
    setState(() => _paying = true);
    final ok = await ref.read(paymentRepoProvider).payBooking(view: v, caution: c, provider: _provider, phone: _phone.text);
    if (!mounted) return;
    setState(() => _paying = false);
    toast(context, ok ? 'Paiement simulé réussi. Réservation confirmée.' : 'Échec : numéro invalide (attendu : 6XXXXXXXX).', error: !ok);
  }

  Future<void> _nextInstallment(Caution c) async {
    setState(() => _paying = true);
    final ok = await ref.read(paymentRepoProvider).payNextInstallment(caution: c, provider: _provider, phone: _phone.text);
    if (!mounted) return;
    setState(() => _paying = false);
    toast(context, ok ? 'Échéance de caution payée.' : 'Échec : numéro invalide.', error: !ok);
  }

  Future<void> _dispute(BookingView v, Profile me) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ouvrir un litige'),
        content: TextField(controller: reason, decoration: dec('Motif (ex. rayure portière)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ouvrir')),
        ],
      ),
    );
    if (ok == true && reason.text.trim().isNotEmpty) {
      await ref.read(inspectionRepoProvider).flagDispute(v, me.id, reason.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(bookingProvider(widget.id)).valueOrNull;
    final me = ref.watch(currentProfileProvider).valueOrNull;
    final caution = ref.watch(cautionProvider(widget.id)).valueOrNull;
    final payments = ref.watch(paymentsProvider(widget.id)).valueOrNull ?? const <Payment>[];
    final inspections = ref.watch(inspectionsProvider(widget.id)).valueOrNull ?? const <Inspection>[];
    final reviews = ref.watch(bookingReviewsProvider(widget.id)).valueOrNull ?? const <Review>[];
    if (v == null || me == null) return const Center(child: CircularProgressIndicator(color: C.ink));

    final b = v.booking;
    final isClient = me.id == b.clientId;
    final isOwner = me.id == v.vehicle.ownerId;
    final isAdmin = me.role == 'admin';
    final first = caution == null ? 0 : (caution.totalAmount / caution.installments).ceil();
    final before = inspections.where((i) => i.kind == 'before').toList();
    final after = inspections.where((i) => i.kind == 'after').toList();
    final myReview = reviews.where((r) => r.authorId == me.id).toList();

    final head = Card2(
      child: Row(children: [
        SizedBox(width: 150, child: FloatingVehicle(category: v.vehicle.category, color: Color(v.vehicle.bodyColor), width: 140, floating: false, assetSeed: v.vehicle.id)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('RÉSERVATION #${b.id}', style: T.caption),
            const SizedBox(height: 6),
            Text('${v.vehicle.brand} ${v.vehicle.model}', style: T.h2),
            const SizedBox(height: 4),
            Text('${fmtDate(b.startDate)} → ${fmtDate(b.endDate)} · ${v.vehicle.city}', style: T.small),
            Text('Client : ${v.client.fullName}${b.withDriver ? ' · avec chauffeur' : ''}', style: T.small),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              Tag(statusLabel(b.status), color: statusColor(b.status), filled: true),
              Tag(xaf(b.amount)),
            ]),
          ]),
        ),
      ]),
    );

    // Paiement
    Widget? payCard;
    if (b.status == 'pending' && isClient && caution != null) {
      payCard = Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('PAIEMENT MOBILE MONEY · SANDBOX', style: T.caption),
          const SizedBox(height: 12),
          Row(children: [
            for (final p in const ['MTN MoMo', 'Orange Money'])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(p),
                  selected: _provider == p,
                  showCheckmark: false,
                  selectedColor: C.ink,
                  labelStyle: TextStyle(color: _provider == p ? Colors.white : C.ink),
                  onSelected: (_) => setState(() => _provider = p),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: dec('Numéro Mobile Money', hint: '6XXXXXXXX')),
          const SizedBox(height: 14),
          _row('Location', xaf(b.amount)),
          _row('Caution – 1ère échéance (${caution.installments}× max)', xaf(first)),
          const Divider(),
          _row('Total à payer maintenant', xaf(b.amount + first), bold: true),
          const SizedBox(height: 14),
          PillButton(label: 'Payer ${xaf(b.amount + first)}', accent: true, loading: _paying, onPressed: () => _pay(v, caution)),
          const SizedBox(height: 8),
          Text('Aucun débit réel : le paiement est simulé. Un numéro mobile camerounais valide (9 chiffres, commençant par 6) réussit.', style: T.small.copyWith(fontSize: 12)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => ref.read(bookingRepoProvider).cancel(v, me.id), child: const Text('Annuler la réservation', style: TextStyle(color: C.bad))),
          ),
        ]),
      );
    }

    // Caution
    Widget? cautionCard;
    if (caution != null && b.status != 'pending') {
      final left = caution.totalAmount - caution.paidAmount;
      cautionCard = Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('CAUTION FLEX', style: T.caption),
            const Spacer(),
            Tag(caution.status == 'held' ? 'Séquestre' : caution.status, color: statusColor(caution.status)),
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: caution.totalAmount == 0 ? 0 : caution.paidAmount / caution.totalAmount,
              minHeight: 8,
              color: C.ink,
              backgroundColor: C.line,
            ),
          ),
          const SizedBox(height: 10),
          _row('Versé en séquestre', xaf(caution.paidAmount)),
          _row('Montant total', xaf(caution.totalAmount)),
          _row('Échéances', '${caution.installments}'),
          if (isClient && left > 0 && caution.status == 'held' && b.status != 'cancelled') ...[
            const SizedBox(height: 12),
            TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: dec('Numéro Mobile Money')),
            const SizedBox(height: 10),
            PillButton(label: 'Payer l\'échéance suivante', outlined: true, loading: _paying, onPressed: () => _nextInstallment(caution)),
          ],
          if (caution.status == 'released') Padding(padding: const EdgeInsets.only(top: 8), child: Text('Caution restituée automatiquement après validation du retour.', style: T.small.copyWith(color: C.ok))),
        ]),
      );
    }

    // Actions
    final actions = <Widget>[];
    if (isClient && b.status == 'confirmed') {
      actions.add(PillButton(label: 'État des lieux · départ', icon: Icons.photo_camera_outlined, onPressed: () => context.go('/inspection/${b.id}/before')));
    }
    if (isClient && b.status == 'active' && after.isEmpty) {
      actions.add(PillButton(label: 'État des lieux · retour', icon: Icons.photo_camera_outlined, onPressed: () => context.go('/inspection/${b.id}/after')));
    }
    if (b.status == 'confirmed' || b.status == 'active') {
      actions.add(PillButton(label: 'Attestation PDF', outlined: true, icon: Icons.picture_as_pdf_outlined, onPressed: () => printAttestation(v)));
    }
    if (isClient && b.status == 'confirmed') {
      actions.add(PillButton(label: 'Annuler', outlined: true, onPressed: () => ref.read(bookingRepoProvider).cancel(v, me.id)));
    }
    if (isOwner && b.status == 'active' && after.isNotEmpty) {
      actions.add(PillButton(label: 'Ouvrir un litige', outlined: true, icon: Icons.report_gmailerrorred_outlined, onPressed: () => _dispute(v, me)));
    }

    Widget inspectionCard() {
      Widget thumbs(Inspection i) {
        final photos = InspectionRepository.decodePhotos(i.photosJson);
        return SizedBox(
          height: 70,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final e in photos.entries)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(e.value, width: 92, height: 70, fit: BoxFit.cover)),
              ),
          ]),
        );
      }

      Widget block(String title, List<Inspection> l) {
        if (l.isEmpty) return Text('$title : en attente', style: T.small);
        final i = l.last;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(title, style: T.title.copyWith(fontSize: 14)),
            const SizedBox(width: 8),
            Tag(i.validated ? 'Validé par le loueur' : 'Non validé', color: i.validated ? C.ok : C.warn),
          ]),
          const SizedBox(height: 8),
          thumbs(i),
          const SizedBox(height: 6),
          Text('Signé ${fmtDate(i.createdAt)} · SHA-256 ${i.signatureHash.substring(0, 16)}…', style: T.small.copyWith(fontSize: 11.5)),
          if (i.notes.isNotEmpty) Text('Notes : ${i.notes}', style: T.small),
          if (isOwner && !i.validated)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PillButton(
                expand: false,
                label: i.kind == 'after' ? 'Valider le retour et libérer la caution' : 'Valider le départ',
                onPressed: () => ref.read(inspectionRepoProvider).validate(i, v, me.id),
              ),
            ),
        ]);
      }

      return Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ÉTATS DES LIEUX · AVANT / APRÈS', style: T.caption),
          const SizedBox(height: 12),
          block('Départ', before),
          const SizedBox(height: 16),
          block('Retour', after),
        ]),
      );
    }

    // Avis
    Widget? reviewCard;
    if (b.status == 'completed' && (isClient || isOwner) && myReview.isEmpty) {
      reviewCard = Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isClient ? 'NOTEZ VOTRE LOCATION' : 'NOTEZ LE CLIENT', style: T.caption),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                onPressed: () => setState(() => _rating = i),
                icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded, color: C.ink),
              ),
          ]),
          TextField(controller: _comment, decoration: dec('Commentaire')),
          const SizedBox(height: 12),
          PillButton(
            label: 'Envoyer l\'avis',
            onPressed: () async {
              final repo = ref.read(reviewRepoProvider);
              if (isClient) {
                await repo.add(bookingId: b.id, authorId: me.id, targetType: 'vehicle', targetId: v.vehicle.id, rating: _rating, comment: _comment.text);
                if (b.driverId != null) {
                  await repo.add(bookingId: b.id, authorId: me.id, targetType: 'driver', targetId: b.driverId!, rating: _rating, comment: _comment.text);
                }
              } else {
                await repo.add(bookingId: b.id, authorId: me.id, targetType: 'profile', targetId: b.clientId, rating: _rating, comment: _comment.text);
              }
              if (mounted) toast(context, 'Merci pour votre avis.');
            },
          ),
        ]),
      );
    }

    final qr = (b.status == 'confirmed' || b.status == 'active')
        ? Card2(
            child: Row(children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(6),
                child: QrImageView(data: attestationPayload(v), size: 120, backgroundColor: Colors.white),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('VROOM CHECKPOINT', style: T.caption),
                  const SizedBox(height: 6),
                  Text('Présentez ce QR lors d\'un contrôle routier avec vos documents.', style: T.small),
                ]),
              ),
            ]),
          )
        : null;

    final pay = payments.isEmpty
        ? null
        : Card2(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('HISTORIQUE DES PAIEMENTS', style: T.caption),
              const SizedBox(height: 10),
              for (final p in payments)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text('${p.type == 'rental' ? 'Location' : 'Caution'} · ${p.provider} · ${p.reference}', style: T.small.copyWith(color: C.ink, fontSize: 12.5), overflow: TextOverflow.ellipsis)),
                    Text(xaf(p.amount), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(width: 8),
                    Tag(p.status, color: p.status == 'paid' ? C.ok : C.bad),
                  ]),
                ),
            ]),
          );

    final blocks = <Widget>[head, if (payCard != null) payCard, if (cautionCard != null) cautionCard, if (qr != null) qr];
    if (actions.isNotEmpty) blocks.add(Wrap(spacing: 10, runSpacing: 10, children: [for (final a in actions) SizedBox(width: 260, child: a)]));
    if (before.isNotEmpty || after.isNotEmpty) blocks.add(inspectionCard());
    if (reviewCard != null) blocks.add(reviewCard);
    if (pay != null) blocks.add(pay);
    if (isAdmin && b.status == 'dispute') blocks.add(Card2(child: Text('Litige en cours : à arbitrer depuis l\'espace Administration.', style: T.small)));

    return SingleChildScrollView(
      child: PageWidth(
        max: 860,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextButton.icon(
              onPressed: () => context.go(isOwner ? '/owner' : '/bookings'),
              icon: const Icon(Icons.arrow_back_rounded, size: 18, color: C.ink),
              label: const Text('Retour', style: TextStyle(color: C.ink)),
            ),
            for (final w in blocks) Padding(padding: const EdgeInsets.only(bottom: 14), child: w),
          ]),
        ),
      ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(a, style: T.small.copyWith(color: C.ink, fontWeight: bold ? FontWeight.w700 : FontWeight.w400))),
          const SizedBox(width: 10),
          Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600, fontSize: bold ? 16 : 14)),
        ]),
      );
}

// utilitaire pour éviter l'avertissement d'import inutilisé
String jsonPretty(Object o) => const JsonEncoder.withIndent('  ').convert(o);
