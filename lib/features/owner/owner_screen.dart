import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/floating_vehicle.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';

class OwnerScreen extends ConsumerStatefulWidget {
  const OwnerScreen({super.key});
  @override
  ConsumerState<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends ConsumerState<OwnerScreen> {
  int _tab = 0;
  DateTime _focused = DateTime.now();
  DateTime? _selected;

  static const _tabs = ['Aperçu', 'Véhicules', 'Réservations', 'Calendrier'];
  static const _months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin', 'Juil', 'Août', 'Sep', 'Oct', 'Nov', 'Déc'];

  bool _counts(BookingView b) => !{'pending', 'cancelled'}.contains(b.booking.status);

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    if (me == null) return const SizedBox();
    if (me.role != 'owner') {
      return const Center(child: Text('Espace réservé aux loueurs. Connectez-vous avec un profil Loueur.'));
    }
    final vehicles = ref.watch(ownerVehiclesProvider(me.id)).valueOrNull ?? const <Vehicle>[];
    final bookings = ref.watch(ownerBookingsProvider(me.id)).valueOrNull ?? const <BookingView>[];

    return SingleChildScrollView(
      child: PageWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            sectionTitle('TABLEAU DE BORD LOUEUR', me.fullName),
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
            const SizedBox(height: 22),
            if (_tab == 0) _overview(vehicles, bookings),
            if (_tab == 1) _vehiclesTab(vehicles),
            if (_tab == 2) _bookingsTab(bookings),
            if (_tab == 3) _calendarTab(bookings),
          ]),
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(), style: T.caption),
          const SizedBox(height: 10),
          Text(value, style: T.h2),
        ]),
      );

  Widget _overview(List<Vehicle> vehicles, List<BookingView> bookings) {
    final now = DateTime.now();
    final paid = bookings.where(_counts).toList();
    final monthRev = paid.where((b) => b.booking.startDate.year == now.year && b.booking.startDate.month == now.month).fold<int>(0, (a, b) => a + b.booking.amount);
    final active = bookings.where((b) => b.booking.status == 'active' || b.booking.status == 'confirmed').length;
    var bookedDays = 0;
    for (final b in paid) {
      for (var i = 0; i < 30; i++) {
        final d = now.add(Duration(days: i));
        if (!d.isBefore(b.booking.startDate) && d.isBefore(b.booking.endDate)) bookedDays++;
      }
    }
    final occ = vehicles.isEmpty ? 0 : (bookedDays / (vehicles.length * 30) * 100).round();

    final data = List<int>.filled(6, 0);
    final labels = List<String>.filled(6, '');
    for (var i = 0; i < 6; i++) {
      final m = DateTime(now.year, now.month - (5 - i), 1);
      labels[i] = _months[m.month - 1];
      data[i] = paid.where((b) => b.booking.startDate.year == m.year && b.booking.startDate.month == m.month).fold<int>(0, (a, b) => a + b.booking.amount);
    }
    final maxY = math.max(1, data.reduce(math.max)).toDouble() * 1.2;

    final stats = [
      _stat('Revenus du mois', xaf(monthRev)),
      _stat('Locations en cours / à venir', '$active'),
      _stat('Occupation (30 j)', '$occ %'),
      _stat('Flotte', '${vehicles.length} véhicules'),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (ctx, c) {
        final cols = c.maxWidth > 800 ? 4 : 2;
        final w = (c.maxWidth - 14 * (cols - 1)) / cols;
        return Wrap(spacing: 14, runSpacing: 14, children: [for (final s in stats) SizedBox(width: w, child: s)]);
      }),
      const SizedBox(height: 20),
      Card2(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('REVENUS · 6 DERNIERS MOIS (FCFA)', style: T.caption),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: BarChart(BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, meta) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(labels[v.toInt().clamp(0, 5)], style: const TextStyle(fontSize: 11, color: C.muted)),
                    ),
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < 6; i++)
                  BarChartGroupData(x: i, barRods: [
                    BarChartRodData(toY: data[i].toDouble(), color: i == 5 ? C.accent : C.ink, width: 22, borderRadius: BorderRadius.circular(6)),
                  ]),
              ],
            )),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      PillButton(label: 'Exporter les réservations (CSV)', expand: false, outlined: true, icon: Icons.download_outlined, onPressed: () => _csv(bookings)),
    ]);
  }

  void _csv(List<BookingView> bookings) {
    final b = StringBuffer('id,client,vehicule,debut,fin,statut,montant_fcfa\n');
    for (final v in bookings) {
      b.writeln('${v.booking.id},"${v.client.fullName}","${v.vehicle.brand} ${v.vehicle.model}",${fmtDate(v.booking.startDate)},${fmtDate(v.booking.endDate)},${v.booking.status},${v.booking.amount}');
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export CSV'),
        content: SizedBox(width: 560, child: SingleChildScrollView(child: SelectableText(b.toString(), style: const TextStyle(fontSize: 12, fontFamily: 'monospace')))),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: b.toString()));
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) toast(context, 'CSV copié dans le presse-papiers.');
            },
            child: const Text('Copier'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
        ],
      ),
    );
  }

  Widget _vehiclesTab(List<Vehicle> vehicles) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PillButton(label: 'Ajouter un véhicule', expand: false, icon: Icons.add_rounded, onPressed: () => context.go('/owner/vehicle/new')),
      const SizedBox(height: 16),
      for (final v in vehicles)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card2(
            child: Row(children: [
              SizedBox(width: 110, child: FloatingVehicle(category: v.category, color: Color(v.bodyColor), width: 100, floating: false, photo: v.photo, assetSeed: v.id)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${v.brand} ${v.model}', style: T.title),
                  Text('${v.plate} · ${v.city} · ${xaf(v.pricePerDay)}/j', style: T.small),
                  const SizedBox(height: 6),
                  Tag(v.status == 'available' ? 'Disponible' : 'En maintenance', color: v.status == 'available' ? C.ok : C.warn),
                ]),
              ),
              IconButton(onPressed: () => context.go('/owner/vehicle/${v.id}'), icon: const Icon(Icons.edit_outlined)),
              IconButton(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('Supprimer ${v.brand} ${v.model} ?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Non')),
                        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
                      ],
                    ),
                  );
                  if (ok == true) await ref.read(vehicleRepoProvider).delete(v.id);
                },
                icon: const Icon(Icons.delete_outline, color: C.bad),
              ),
            ]),
          ),
        ),
    ]);
  }

  Widget _bookingTile(BookingView b) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card2(
          onTap: () => context.go('/booking/${b.booking.id}'),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('#${b.booking.id} · ${b.vehicle.brand} ${b.vehicle.model}', style: T.title.copyWith(fontSize: 15)),
                Text('${b.client.fullName} · ${fmtDate(b.booking.startDate)} → ${fmtDate(b.booking.endDate)}', style: T.small),
              ]),
            ),
            Text(xaf(b.booking.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            Tag(statusLabel(b.booking.status), color: statusColor(b.booking.status)),
          ]),
        ),
      );

  Widget _bookingsTab(List<BookingView> bookings) {
    if (bookings.isEmpty) return Card2(child: Text('Aucune réservation.', style: T.small));
    return Column(children: [for (final b in bookings) _bookingTile(b)]);
  }

  Widget _calendarTab(List<BookingView> bookings) {
    List<BookingView> on(DateTime d) => bookings.where((b) {
          if (!_counts(b)) return false;
          final day = DateTime(d.year, d.month, d.day);
          return !day.isBefore(DateTime(b.booking.startDate.year, b.booking.startDate.month, b.booking.startDate.day)) && day.isBefore(b.booking.endDate);
        }).toList();
    final list = on(_selected ?? DateTime.now());
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Card2(
        child: TableCalendar<BookingView>(
          firstDay: DateTime.now().subtract(const Duration(days: 365)),
          lastDay: DateTime.now().add(const Duration(days: 365)),
          focusedDay: _focused,
          selectedDayPredicate: (d) => _selected != null && isSameDay(_selected, d),
          eventLoader: on,
          startingDayOfWeek: StartingDayOfWeek.monday,
          headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
          calendarStyle: const CalendarStyle(
            selectedDecoration: BoxDecoration(color: C.ink, shape: BoxShape.circle),
            todayDecoration: BoxDecoration(color: C.line, shape: BoxShape.circle),
            todayTextStyle: TextStyle(color: C.ink),
            markerDecoration: BoxDecoration(color: C.accent, shape: BoxShape.circle),
          ),
          onDaySelected: (s, f) => setState(() {
            _selected = s;
            _focused = f;
          }),
          onPageChanged: (f) => _focused = f,
        ),
      ),
      const SizedBox(height: 14),
      Text('RÉSERVATIONS DU JOUR', style: T.caption),
      const SizedBox(height: 8),
      if (list.isEmpty) Text('Aucune réservation ce jour-là.', style: T.small),
      for (final b in list) _bookingTile(b),
    ]);
  }
}
