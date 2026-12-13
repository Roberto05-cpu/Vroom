import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pick_image.dart';
import '../../core/widgets/floating_vehicle.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../providers.dart';

class VehicleFormScreen extends ConsumerStatefulWidget {
  const VehicleFormScreen({super.key, required this.idParam});
  final String idParam;
  @override
  ConsumerState<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends ConsumerState<VehicleFormScreen> {
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _plate = TextEditingController();
  final _year = TextEditingController(text: '2021');
  final _price = TextEditingController(text: '30000');
  final _seats = TextEditingController(text: '5');
  final _desc = TextEditingController();
  String _city = 'Douala';
  String _cat = 'sedan';
  String _trans = 'Manuelle';
  String _fuel = 'Essence';
  String _status = 'available';
  int _color = 0xFF2B2B2B;
  bool _rain = false;
  bool _driver = true;
  Uint8List? _photo;
  bool _loaded = false;
  bool _loading = false;
  int? _editId;

  static const _colors = [0xFFF1F1EE, 0xFF15171B, 0xFFB9BCC1, 0xFF2E4A7D, 0xFFC8321E, 0xFF3F6B4E, 0xFFE0702A, 0xFFE8B923];

  @override
  void initState() {
    super.initState();
    _editId = int.tryParse(widget.idParam);
    if (_editId == null) _loaded = true;
  }

  Future<void> _load() async {
    final v = await ref.read(vehicleRepoProvider).getById(_editId!);
    if (v == null || !mounted) return;
    setState(() {
      _brand.text = v.brand;
      _model.text = v.model;
      _plate.text = v.plate;
      _year.text = '${v.year}';
      _price.text = '${v.pricePerDay}';
      _seats.text = '${v.seats}';
      _desc.text = v.description;
      _city = v.city;
      _cat = v.category;
      _trans = v.transmission;
      _fuel = v.fuel;
      _status = v.status;
      _color = v.bodyColor;
      _rain = v.rainReady;
      _driver = v.driverAvailable;
      _photo = v.photo;
      _loaded = true;
    });
  }

  Widget _chips(List<String> opts, String cur, void Function(String) set, {Map<String, String>? labels}) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in opts)
          ChoiceChip(
            label: Text(labels?[o] ?? o),
            selected: cur == o,
            showCheckmark: false,
            selectedColor: C.ink,
            backgroundColor: C.white,
            labelStyle: TextStyle(color: cur == o ? Colors.white : C.ink),
            onSelected: (_) => setState(() => set(o)),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    if (me == null) return const SizedBox();
    if (!_loaded && _editId != null) {
      if (!_loading) {
        _loading = true;
        _load();
      }
      return const Center(child: CircularProgressIndicator(color: C.ink));
    }
    return SingleChildScrollView(
      child: PageWidth(
        max: 760,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('LOUEUR', _editId == null ? 'Nouveau véhicule' : 'Modifier le véhicule'),
            const SizedBox(height: 16),
            Center(child: FloatingVehicle(category: _cat, color: Color(_color), width: 320, photo: _photo, assetSeed: _editId ?? 0)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: TextField(controller: _brand, decoration: dec('Marque'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _model, decoration: dec('Modèle'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _plate, decoration: dec('Immatriculation'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _year, keyboardType: TextInputType.number, decoration: dec('Année'))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _price, keyboardType: TextInputType.number, decoration: dec('Prix / jour (FCFA)'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _seats, keyboardType: TextInputType.number, decoration: dec('Places'))),
            ]),
            const SizedBox(height: 16),
            Text('VILLE', style: T.caption),
            const SizedBox(height: 8),
            _chips(const ['Douala', 'Yaoundé'], _city, (v) => _city = v),
            const SizedBox(height: 14),
            Text('CATÉGORIE', style: T.caption),
            const SizedBox(height: 8),
            _chips(categoryLabels.keys.toList(), _cat, (v) => _cat = v, labels: categoryLabels),
            const SizedBox(height: 14),
            Text('BOÎTE / CARBURANT', style: T.caption),
            const SizedBox(height: 8),
            _chips(const ['Manuelle', 'Automatique'], _trans, (v) => _trans = v),
            const SizedBox(height: 8),
            _chips(const ['Essence', 'Diesel', 'Hybride'], _fuel, (v) => _fuel = v),
            const SizedBox(height: 14),
            Text('COULEUR', style: T.caption),
            const SizedBox(height: 8),
            Wrap(spacing: 10, children: [
              for (final c in _colors)
                GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle, border: Border.all(color: _color == c ? C.accent : C.line, width: _color == c ? 3 : 1)),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
            Text('STATUT', style: T.caption),
            const SizedBox(height: 8),
            _chips(const ['available', 'maintenance'], _status, (v) => _status = v, labels: const {'available': 'Disponible', 'maintenance': 'Maintenance'}),
            SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: C.ink, title: const Text('Prêt pour la saison des pluies'), value: _rain, onChanged: (v) => setState(() => _rain = v)),
            SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: C.ink, title: const Text('Chauffeur+ possible'), value: _driver, onChanged: (v) => setState(() => _driver = v)),
            TextField(controller: _desc, maxLines: 3, decoration: dec('Description')),
            const SizedBox(height: 14),
            PillButton(
              label: _photo == null ? 'Ajouter une photo (optionnel)' : 'Changer la photo',
              outlined: true,
              icon: Icons.photo_outlined,
              onPressed: () async {
                final b = await pickImageBytes(context);
                if (b != null) setState(() => _photo = b);
              },
            ),
            const SizedBox(height: 14),
            PillButton(
              label: 'Enregistrer',
              accent: true,
              onPressed: () async {
                final price = int.tryParse(_price.text.trim());
                if (_brand.text.trim().isEmpty || _model.text.trim().isEmpty || price == null) {
                  toast(context, 'Marque, modèle et prix valides requis.', error: true);
                  return;
                }
                await ref.read(vehicleRepoProvider).save(VehiclesCompanion(
                      id: _editId == null ? const Value.absent() : Value(_editId!),
                      ownerId: Value(me.id),
                      brand: Value(_brand.text.trim()),
                      model: Value(_model.text.trim()),
                      plate: Value(_plate.text.trim()),
                      year: Value(int.tryParse(_year.text.trim()) ?? 2021),
                      category: Value(_cat),
                      bodyColor: Value(_color),
                      pricePerDay: Value(price),
                      city: Value(_city),
                      seats: Value(int.tryParse(_seats.text.trim()) ?? 5),
                      transmission: Value(_trans),
                      fuel: Value(_fuel),
                      description: Value(_desc.text.trim()),
                      status: Value(_status),
                      rainReady: Value(_rain),
                      driverAvailable: Value(_driver),
                      photo: Value(_photo),
                    ));
                if (context.mounted) context.go('/owner');
              },
            ),
          ]),
        ),
      ),
    );
  }
}
