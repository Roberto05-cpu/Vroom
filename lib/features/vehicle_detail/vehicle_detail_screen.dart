import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/floating_vehicle.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';

class VehicleDetailScreen extends ConsumerStatefulWidget {
  const VehicleDetailScreen({super.key, required this.id});
  final int id;
  @override
  ConsumerState<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends ConsumerState<VehicleDetailScreen> {
  int _days = 3;
  late DateTime _start = DateTime.now().add(const Duration(days: 1));
  bool _withDriver = false;
  Driver? _driver;
  bool _expanded = false;
  bool _busy = false;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _start = d);
  }

  Future<void> _reserve(Vehicle v, Profile me) async {
    if (me.role != 'client') {
      toast(context, 'Connectez-vous avec un profil Client pour réserver.', error: true);
      return;
    }
    if (me.kycStatus != 'approved') {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('KYC requis'),
          content: Text(me.kycStatus == 'pending'
              ? 'Votre KYC est en attente de validation par un administrateur.'
              : 'Pour réserver, vérifiez votre identité (CNI, permis, selfie).'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Plus tard')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Faire le KYC')),
          ],
        ),
      );
      if (go == true && mounted) context.go('/kyc');
      return;
    }
    if (_withDriver && _driver == null) {
      toast(context, 'Choisissez un chauffeur Chauffeur+.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(bookingRepoProvider);
      final end = _start.add(Duration(days: _days));
      final free = await repo.isFree(v.id, _start, end);
      if (!free) {
        if (mounted) toast(context, 'Ce véhicule est déjà réservé sur ces dates.', error: true);
        return;
      }
      final id = await repo.create(client: me, vehicle: v, start: _start, days: _days, driver: _withDriver ? _driver : null);
      if (mounted) context.go('/booking/$id');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(vehicleProvider(widget.id)).valueOrNull;
    final me = ref.watch(currentProfileProvider).valueOrNull;
    final drivers = (ref.watch(driversProvider).valueOrNull ?? const <Driver>[])
        .where((d) => d.verificationStatus == 'verified')
        .toList();
    final reviews = ref.watch(vehicleReviewsProvider(widget.id)).valueOrNull ?? const <Review>[];
    if (v == null) return const Center(child: CircularProgressIndicator(color: C.ink));

    final wide = isWide(context);
    final perDay = v.pricePerDay + (_withDriver && _driver != null ? _driver!.pricePerDay : 0);
    final total = perDay * _days;
    final rule = ScoreRepository.cautionRule(me?.score ?? 0, v.pricePerDay);
    final end = _start.add(Duration(days: _days));

    final stage = Container(
      margin: EdgeInsets.all(wide ? 0 : 0),
      child: Stack(children: [
        Positioned(
          top: 8,
          right: 8,
          child: TextButton.icon(
            onPressed: () => context.canPop() ? context.pop() : context.go('/catalog'),
            icon: const Icon(Icons.close_rounded, size: 18, color: C.ink),
            label: Text(ref.tr('close'), style: const TextStyle(color: C.ink, fontSize: 12)),
          ),
        ),
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: wide ? 60 : 36),
            child: FloatingVehicle(
              category: v.category,
              color: Color(v.bodyColor),
              width: wide ? 640 : MediaQuery.sizeOf(context).width - 40,
              interactive: true,
              photo: v.photo,
              assetSeed: v.id,
              heroTag: 'veh-${v.id}',
            ),
          ),
        ),
      ]),
    );

    Widget durBox(int d) {
      final sel = _days == d;
      return GestureDetector(
        onTap: () => setState(() => _days = d),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Container(
            width: 52,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel ? C.ink : C.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sel ? C.ink : C.line),
            ),
            child: Text('$d', style: TextStyle(color: sel ? Colors.white : C.ink, fontWeight: FontWeight.w600)),
          ),
        ),
      );
    }

    final panel = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${v.brand.toUpperCase()} · ${v.year} · ${v.city.toUpperCase()}', style: T.caption),
      const SizedBox(height: 10),
      Text('${v.brand}\n${v.model}'.toUpperCase(), style: T.h1.copyWith(fontSize: 30, height: 1.05)),
      const SizedBox(height: 10),
      Text('${xaf(v.pricePerDay)} ${ref.tr('perday')}', style: T.price),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Tag(categoryLabels[v.category] ?? v.category),
        Tag('${v.seats} places'),
        Tag(v.transmission),
        Tag(v.fuel),
        if (v.rainReady) const Tag('Route des Pluies', color: C.ok, filled: true),
      ]),
      const SizedBox(height: 22),
      Text(ref.tr('duration'), style: T.caption),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final d in const [1, 3, 7, 14]) durBox(d)]),
      const SizedBox(height: 18),
      Text(ref.tr('start'), style: T.caption),
      const SizedBox(height: 8),
      PillButton(label: '${fmtDate(_start)}  →  ${fmtDate(end)}', outlined: true, icon: Icons.calendar_today_outlined, onPressed: _pickDate),
      if (v.driverAvailable) ...[
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: Text('Chauffeur+ (vérifié)', style: T.title.copyWith(fontSize: 15))),
          Switch(
            value: _withDriver,
            activeColor: C.ink,
            onChanged: (x) => setState(() {
              _withDriver = x;
              if (!x) _driver = null;
            }),
          ),
        ]),
        if (_withDriver)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in drivers.where((d) => d.city == v.city || true))
              ChoiceChip(
                label: Text('${d.fullName} · ${xaf(d.pricePerDay)}/j'),
                selected: _driver?.id == d.id,
                showCheckmark: false,
                selectedColor: C.ink,
                labelStyle: TextStyle(color: _driver?.id == d.id ? Colors.white : C.ink, fontSize: 12.5),
                onSelected: (_) => setState(() => _driver = d),
              ),
          ]),
      ],
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
        child: Column(children: [
          _line('Location · $_days j × ${xaf(perDay)}', xaf(total)),
          const SizedBox(height: 8),
          _line('Caution Flex (${rule.installments}× max)', xaf(rule.amount)),
          if (rule.discountPct > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Align(alignment: Alignment.centerLeft, child: Text('−${rule.discountPct}% grâce à votre Vroom Score de ${me?.score ?? 0}', style: T.small.copyWith(color: C.ok))),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      PillButton(
        label: '${ref.tr('book')} · ${xaf(total)}',
        loading: _busy,
        accent: true,
        onPressed: me == null ? null : () => _reserve(v, me),
      ),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Text('${ref.tr('details')} ${_expanded ? '↑' : '→'}', style: const TextStyle(color: C.ink, fontSize: 12.5, decoration: TextDecoration.underline)),
        ),
      ),
      if (_expanded) ...[
        Text(v.description, style: T.body),
        const SizedBox(height: 12),
        Text('Immatriculation : ${v.plate}', style: T.small),
        const SizedBox(height: 16),
        Text('AVIS', style: T.caption),
        const SizedBox(height: 8),
        if (reviews.isEmpty) Text('Pas encore d\'avis.', style: T.small),
        for (final r in reviews.take(4))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stars(r.rating.toDouble(), size: 14),
              const SizedBox(height: 2),
              Text(r.comment, style: T.small),
            ]),
          ),
      ],
    ]);

    return SingleChildScrollView(
      child: PageWidth(
        child: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: stage),
                const SizedBox(width: 40),
                SizedBox(width: 380, child: Padding(padding: const EdgeInsets.only(top: 40, bottom: 48), child: panel)),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                stage,
                Padding(padding: const EdgeInsets.only(bottom: 40), child: panel),
              ]),
      ),
    );
  }

  Widget _line(String a, String b) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(child: Text(a, style: T.small.copyWith(color: C.ink))),
        const SizedBox(width: 12),
        Text(b, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ]);
}
