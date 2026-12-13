import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/floating_vehicle.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehiclesProvider).valueOrNull ?? const <Vehicle>[];
    final phone = isPhone(context);
    return SingleChildScrollView(
      child: Column(children: [
        PageWidth(
          child: Padding(
            padding: EdgeInsets.only(top: phone ? 40 : 72, bottom: 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ref.tr('hero.title'), style: T.display.copyWith(fontSize: phone ? 44 : 76)),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Text(ref.tr('hero.sub'), style: T.small.copyWith(fontSize: 16)),
              ),
              const SizedBox(height: 28),
              PillButton(label: ref.tr('hero.cta'), expand: false, onPressed: () => context.go('/catalog')),
            ]),
          ),
        ),
        _Rail(vehicles: vehicles, caption: ref.tr('rail.caption'), title: ref.tr('rail.title')),
        const SizedBox(height: 56),
        _Lineup(vehicles: vehicles, title: ref.tr('trip.title'), sub: ref.tr('trip.sub'), panel: ref.tr('trip.panel')),
        const SizedBox(height: 56),
        const _Trust(),
        const SizedBox(height: 56),
        const PageWidth(
          child: Padding(
            padding: EdgeInsets.only(bottom: 40),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Vroom · prototype académique 100 % local · Douala / Yaoundé', style: TextStyle(fontSize: 12, color: C.muted)),
            ),
          ),
        ),
      ]),
    );
  }
}

// ───────────────────────── Le Rail ─────────────────────────

class _Rail extends StatefulWidget {
  const _Rail({required this.vehicles, required this.caption, required this.title});
  final List<Vehicle> vehicles;
  final String caption;
  final String title;
  @override
  State<_Rail> createState() => _RailState();
}

class _RailState extends State<_Rail> {
  final _c = ScrollController();
  static const itemW = 280.0;
  static const leftPad = 24.0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _scrollBy(double d) {
    if (!_c.hasClients) return;
    _c.animateTo((_c.offset + d).clamp(0.0, _c.position.maxScrollExtent),
        duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageWidth(
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: sectionTitle(widget.caption, widget.title)),
          if (wide) ...[
            IconButton(onPressed: () => _scrollBy(-itemW * 2), icon: const Icon(Icons.arrow_back_rounded)),
            IconButton(onPressed: () => _scrollBy(itemW * 2), icon: const Icon(Icons.arrow_forward_rounded)),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 360,
        child: ListView.builder(
          controller: _c,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: leftPad),
          itemExtent: itemW,
          itemCount: widget.vehicles.length,
          itemBuilder: (ctx, i) => _RailItem(v: widget.vehicles[i], index: i, controller: _c),
        ),
      ),
    ]);
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.v, required this.index, required this.controller});
  final Vehicle v;
  final int index;
  final ScrollController controller;

  double _scale() {
    try {
      if (controller.hasClients && controller.position.hasViewportDimension) {
        final vw = controller.position.viewportDimension;
        final center = controller.offset + vw / 2;
        final itemCenter = _RailState.leftPad + index * _RailState.itemW + _RailState.itemW / 2;
        final d = ((itemCenter - center).abs() / (vw / 2)).clamp(0.0, 1.0);
        return 1 - 0.14 * d;
      }
    } catch (_) {}
    return 0.9;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final s = _scale();
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.push('/vehicle/${v.id}'),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Stack(children: [
              // le rail
              Positioned(top: 20, left: 0, right: 0, child: Container(height: 2, color: C.ink.withAlpha(190))),
              // étiquette
              Positioned(top: 21, left: 0, right: 0, child: Center(child: PriceTag(xaf(v.pricePerDay).replaceAll(' FCFA', '')))),
              // véhicule
              Positioned(
                top: 100,
                left: 0,
                right: 0,
                child: Transform.scale(
                  scale: s,
                  child: Center(
                    child: FloatingVehicle(category: v.category, color: Color(v.bodyColor), width: 236, photo: v.photo, assetSeed: v.id, heroTag: 'veh-${v.id}'),
                  ),
                ),
              ),
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: Column(children: [
                  Text('${v.brand} ${v.model}', style: T.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text('${categoryLabels[v.category]} · ${v.city}', style: T.small.copyWith(fontSize: 12)),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

// ───────────────────────── Choisissez votre trajet ─────────────────────────

class _Journey {
  final String label;
  final String category;
  final String blurb;
  final Color color;
  const _Journey(this.label, this.category, this.blurb, this.color);
}

const _journeys = [
  _Journey('Ville', 'city', 'Citadines agiles pour Douala et Yaoundé.', Color(0xFFE8B923)),
  _Journey('Affaires', 'sedan', 'Berlines confortables, chauffeur Chauffeur+ possible.', Color(0xFF2E4A7D)),
  _Journey('Famille', 'suv', 'SUV spacieux, 5 à 7 places.', Color(0xFF3F6B4E)),
  _Journey('Brousse', 'pickup', 'Pick-up 4x4 pour pistes et saison des pluies.', Color(0xFFE0702A)),
  _Journey('Groupe', 'van', 'Minibus pour transferts et événements.', Color(0xFFA9ADB3)),
];

class _Lineup extends StatefulWidget {
  const _Lineup({required this.vehicles, required this.title, required this.sub, required this.panel});
  final List<Vehicle> vehicles;
  final String title;
  final String sub;
  final String panel;
  @override
  State<_Lineup> createState() => _LineupState();
}

class _LineupState extends State<_Lineup> {
  int _sel = 0;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final sel = _journeys[_sel];
    final list = widget.vehicles.where((v) => v.category == sel.category).take(3).toList();

    final lineup = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 250,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _journeys.length,
          itemBuilder: (ctx, i) {
            final j = _journeys[i];
            final active = i == _sel;
            return GestureDetector(
              onTap: () => setState(() => _sel = i),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: active ? 1 : 0.55,
                  child: SizedBox(
                    width: 250,
                    child: Stack(alignment: Alignment.topCenter, children: [
                      Positioned(
                        top: 40,
                        child: FloatingVehicle(category: j.category, color: j.color, width: 230, floating: active),
                      ),
                      Positioned(
                        top: 70,
                        right: 70,
                        child: _Hotspot(active: active),
                      ),
                      Positioned(
                        bottom: 4,
                        child: Text(j.label.toUpperCase(), style: T.caption.copyWith(color: active ? C.ink : C.muted)),
                      ),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      Container(height: 1, color: C.line),
    ]);

    final panel = Container(
      width: wide ? 340 : double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.panel, style: T.caption),
        const SizedBox(height: 10),
        Text(sel.label, style: T.h2),
        const SizedBox(height: 6),
        Text(sel.blurb, style: T.small),
        const SizedBox(height: 14),
        if (list.isEmpty) Text('Aucun véhicule dans cette catégorie.', style: T.small),
        for (final v in list)
          InkWell(
            onTap: () => context.push('/vehicle/${v.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${v.brand} ${v.model}', style: T.title.copyWith(fontSize: 15)),
                    Text('${v.city} · ${xaf(v.pricePerDay)}/j', style: T.small.copyWith(fontSize: 12)),
                  ]),
                ),
                const Icon(Icons.arrow_outward_rounded, size: 18),
              ]),
            ),
          ),
        const SizedBox(height: 10),
        PillButton(label: 'Voir tous les ${sel.label.toLowerCase()}', onPressed: () => context.go('/catalog?cat=${sel.category}')),
      ]),
    );

    return PageWidth(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        sectionTitle('TRAJETS', widget.title, sub: widget.sub),
        const SizedBox(height: 28),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: lineup),
            const SizedBox(width: 24),
            panel,
          ])
        else ...[lineup, const SizedBox(height: 20), panel],
      ]),
    );
  }
}

class _Hotspot extends StatefulWidget {
  const _Hotspot({required this.active});
  final bool active;
  @override
  State<_Hotspot> createState() => _HotspotState();
}

class _HotspotState extends State<_Hotspot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => SizedBox(
        width: 34,
        height: 34,
        child: Stack(alignment: Alignment.center, children: [
          if (widget.active)
            Container(
              width: 14 + 20 * _c.value,
              height: 14 + 20 * _c.value,
              decoration: BoxDecoration(shape: BoxShape.circle, color: C.ink.withAlpha((90 * (1 - _c.value)).round())),
            ),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 2)),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Confiance ─────────────────────────

class _Trust extends StatelessWidget {
  const _Trust();
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final items = const [
      (Icons.verified_user_outlined, 'Vroom Score', 'Un score de confiance explicable sur 100 qui réduit votre caution.'),
      (Icons.account_balance_wallet_outlined, 'Caution Flex', 'Caution échelonnable en 1 à 3 fois selon votre score, séquestre simulé.'),
      (Icons.photo_camera_outlined, 'États des lieux guidés', 'Photos avant/après, signature horodatée et empreinte SHA-256.'),
    ];
    final cards = [
      for (final it in items)
        Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(it.$1, size: 28),
            const SizedBox(height: 14),
            Text(it.$2, style: T.title),
            const SizedBox(height: 6),
            Text(it.$3, style: T.small),
          ]),
        ),
    ];
    return PageWidth(
      child: wide
          ? Row(children: [for (var i = 0; i < cards.length; i++) ...[if (i > 0) const SizedBox(width: 16), Expanded(child: cards[i])]])
          : Column(children: [for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 12), child: c)]),
    );
  }
}
