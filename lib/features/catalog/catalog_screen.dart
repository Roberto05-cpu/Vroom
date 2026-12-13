import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/vehicle_card.dart';
import '../../data/db/app_database.dart';
import '../../providers.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key, this.initialCategory, this.initialCity});
  final String? initialCategory;
  final String? initialCity;
  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String _q = '';
  String? _city;
  String? _cat;
  double _maxPrice = 100000;
  bool _rain = false;
  bool _driver = false;

  @override
  void initState() {
    super.initState();
    _cat = widget.initialCategory;
    _city = widget.initialCity;
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(vehiclesProvider).valueOrNull ?? const <Vehicle>[];
    final q = _q.trim().toLowerCase();
    final list = all.where((v) {
      if (v.status != 'available') return false;
      if (q.isNotEmpty && !('${v.brand} ${v.model} ${v.city} ${categoryLabels[v.category]}'.toLowerCase().contains(q))) return false;
      if (_city != null && v.city != _city) return false;
      if (_cat != null && v.category != _cat) return false;
      if (v.pricePerDay > _maxPrice) return false;
      if (_rain && !v.rainReady) return false;
      if (_driver && !v.driverAvailable) return false;
      return true;
    }).toList();

    final searchLabel = ref.tr('search');
    final rainLabel = ref.tr('filters.rain');
    final driverLabel = ref.tr('filters.driver');
    final emptyLabel = ref.tr('empty');

    Widget chip(String label, bool sel, VoidCallback onTap) => ChoiceChip(
          label: Text(label),
          selected: sel,
          showCheckmark: false,
          selectedColor: C.ink,
          backgroundColor: C.white,
          side: const BorderSide(color: C.line),
          labelStyle: TextStyle(color: sel ? Colors.white : C.ink, fontSize: 13, fontWeight: FontWeight.w500),
          onSelected: (_) => onTap(),
        );

    return CustomScrollView(slivers: [
      SliverToBoxAdapter(
        child: PageWidth(
          child: Padding(
            padding: const EdgeInsets.only(top: 36, bottom: 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${list.length} VÉHICULES', style: T.caption),
              const SizedBox(height: 8),
              Text(ref.tr('nav.vehicles'), style: T.display.copyWith(fontSize: isPhone(context) ? 40 : 64)),
              const SizedBox(height: 22),
              TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: dec(searchLabel, prefix: const Icon(Icons.search_rounded)),
              ),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                chip('Douala', _city == 'Douala', () => setState(() => _city = _city == 'Douala' ? null : 'Douala')),
                chip('Yaoundé', _city == 'Yaoundé', () => setState(() => _city = _city == 'Yaoundé' ? null : 'Yaoundé')),
                for (final e in categoryLabels.entries) chip(e.value, _cat == e.key, () => setState(() => _cat = _cat == e.key ? null : e.key)),
                chip(rainLabel, _rain, () => setState(() => _rain = !_rain)),
                chip(driverLabel, _driver, () => setState(() => _driver = !_driver)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Text('Budget max : ${xaf(_maxPrice.round())}/j', style: T.small),
                Expanded(
                  child: Slider(
                    value: _maxPrice,
                    min: 15000,
                    max: 100000,
                    divisions: 17,
                    activeColor: C.ink,
                    inactiveColor: C.line,
                    onChanged: (v) => setState(() => _maxPrice = v),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
      if (list.isEmpty)
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(48), child: Center(child: Text(emptyLabel, style: T.small))))
      else
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: isPhone(context) ? 20 : 40).copyWith(bottom: 48),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 360,
              mainAxisExtent: 330,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            delegate: SliverChildBuilderDelegate((ctx, i) => VehicleCard(v: list[i]), childCount: list.length),
          ),
        ),
    ]);
  }
}
