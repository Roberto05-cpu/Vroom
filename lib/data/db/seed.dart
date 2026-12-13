import 'package:drift/drift.dart';

import '../repositories/repositories.dart';
import 'app_database.dart';

/// Données de démonstration (Douala / Yaoundé). Exécuté une seule fois.
Future<void> seedIfEmpty(AppDatabase db) async {
  final count = await (db.selectOnly(db.profiles)..addColumns([db.profiles.id.count()]))
      .map((r) => r.read(db.profiles.id.count()) ?? 0)
      .getSingle();
  if (count > 0) return;

  final now = DateTime.now();

  Future<int> profile(String name, String phone, String role, String kyc, int ageDays) =>
      db.into(db.profiles).insert(ProfilesCompanion.insert(
            fullName: name,
            phone: Value(phone),
            email: Value('${name.toLowerCase().replaceAll(' ', '.')}@mobilo.cm'),
            role: Value(role),
            kycStatus: Value(kyc),
            createdAt: Value(now.subtract(Duration(days: ageDays))),
          ));

  final admin = await profile('Admin Vroom', '690000000', 'admin', 'approved', 400);
  final owner1 = await profile('Douala Premium Cars', '677000001', 'owner', 'approved', 300);
  final owner2 = await profile('Yaoundé Auto Services', '677000002', 'owner', 'approved', 280);
  final awa = await profile('Awa Ngono', '655123456', 'client', 'approved', 220);
  final brice = await profile('Brice Tchoumi', '699888777', 'client', 'none', 5);
  assert(admin > 0 && brice > 0);

  // (marque, modèle, catégorie, couleur ARGB, prix/jour, ville, places, boîte, carburant, pluie, chauffeur, année)
  final data = <List<Object>>[
    ['Toyota', 'Yaris', 'city', 0xFFF1F1EE, 25000, 'Douala', 5, 'Manuelle', 'Essence', false, true, 2020],
    ['Kia', 'Picanto', 'city', 0xFFC8321E, 20000, 'Douala', 4, 'Manuelle', 'Essence', false, false, 2021],
    ['Suzuki', 'Swift', 'city', 0xFFE8B923, 22000, 'Yaoundé', 5, 'Manuelle', 'Essence', false, true, 2019],
    ['Toyota', 'Corolla', 'sedan', 0xFFB9BCC1, 35000, 'Douala', 5, 'Automatique', 'Essence', false, true, 2021],
    ['Honda', 'Civic', 'sedan', 0xFF2E4A7D, 38000, 'Yaoundé', 5, 'Automatique', 'Essence', false, true, 2020],
    ['Renault', 'Logan', 'sedan', 0xFFD8CBB2, 28000, 'Yaoundé', 5, 'Manuelle', 'Diesel', false, true, 2019],
    ['Mercedes', 'C200', 'sedan', 0xFF15171B, 90000, 'Douala', 5, 'Automatique', 'Essence', false, true, 2022],
    ['Suzuki', 'Vitara', 'suv', 0xFF2F6FB5, 45000, 'Douala', 5, 'Manuelle', 'Essence', false, true, 2020],
    ['Hyundai', 'Tucson', 'suv', 0xFF4A4D52, 55000, 'Douala', 5, 'Automatique', 'Diesel', true, true, 2021],
    ['Toyota', 'RAV4', 'suv', 0xFF3F6B4E, 50000, 'Yaoundé', 5, 'Automatique', 'Essence', true, true, 2020],
    ['Toyota', 'Land Cruiser Prado', 'suv', 0xFF0F1012, 85000, 'Douala', 7, 'Automatique', 'Diesel', true, true, 2022],
    ['Toyota', 'Fortuner', 'suv', 0xFFEDEDEA, 72000, 'Yaoundé', 7, 'Automatique', 'Diesel', true, true, 2021],
    ['Toyota', 'Hilux', 'pickup', 0xFFF4F4F2, 65000, 'Douala', 5, 'Manuelle', 'Diesel', true, false, 2021],
    ['Nissan', 'Navara', 'pickup', 0xFF6D7075, 60000, 'Douala', 5, 'Manuelle', 'Diesel', true, false, 2020],
    ['Mitsubishi', 'L200', 'pickup', 0xFFE0702A, 62000, 'Yaoundé', 5, 'Manuelle', 'Diesel', true, false, 2020],
    ['Ford', 'Ranger', 'pickup', 0xFF1F3552, 66000, 'Yaoundé', 5, 'Automatique', 'Diesel', true, false, 2022],
    ['Toyota', 'Hiace', 'van', 0xFFF3F3F1, 70000, 'Douala', 14, 'Manuelle', 'Diesel', false, true, 2019],
    ['Hyundai', 'H1', 'van', 0xFFA9ADB3, 68000, 'Yaoundé', 9, 'Manuelle', 'Diesel', false, true, 2020],
  ];

  final vIds = <int>[];
  var n = 0;
  for (final v in data) {
    n++;
    final city = v[5] as String;
    vIds.add(await db.into(db.vehicles).insert(VehiclesCompanion.insert(
          ownerId: city == 'Douala' ? owner1 : owner2,
          brand: v[0] as String,
          model: v[1] as String,
          category: Value(v[2] as String),
          bodyColor: Value(v[3] as int),
          pricePerDay: v[4] as int,
          city: Value(city),
          seats: Value(v[6] as int),
          transmission: Value(v[7] as String),
          fuel: Value(v[8] as String),
          rainReady: Value(v[9] as bool),
          driverAvailable: Value(v[10] as bool),
          year: Value(v[11] as int),
          plate: Value('${city == 'Douala' ? 'LT' : 'CE'} ${100 + n * 7} ${String.fromCharCode(64 + (n % 26) + 1)}${String.fromCharCode(64 + ((n * 3) % 26) + 1)}'),
          description: Value(
              '${v[0]} ${v[1]} ${v[11]}, entretenu et assuré. Idéal pour ${v[2] == 'pickup' ? 'les pistes et chantiers' : v[2] == 'van' ? 'les groupes et transferts' : 'vos déplacements à $city'}. Documents du véhicule fournis pour les contrôles routiers.'),
        )));
  }

  // Chauffeurs
  final drivers = [
    ['Emmanuel Fotso', 'CM-D-48211', '655000111', 'Douala', 15000, 'verified', 4.8, 12],
    ['Pauline Mbarga', 'CM-D-39002', '655000222', 'Yaoundé', 15000, 'verified', 4.6, 9],
    ['Serge Tagne', 'CM-D-51877', '655000333', 'Douala', 12000, 'verified', 4.4, 5],
    ['Olivier Nkoulou', 'CM-D-60123', '655000444', 'Yaoundé', 12000, 'pending', 0.0, 0],
  ];
  final dIds = <int>[];
  for (final d in drivers) {
    dIds.add(await db.into(db.drivers).insert(DriversCompanion.insert(
          fullName: d[0] as String,
          licenseNo: Value(d[1] as String),
          phone: Value(d[2] as String),
          city: Value(d[3] as String),
          pricePerDay: Value(d[4] as int),
          verificationStatus: Value(d[5] as String),
          ratingAvg: Value(d[6] as double),
          ratingCount: Value(d[7] as int),
        )));
  }

  // Checkpoints de démonstration (coordonnées approximatives, saisis par l'admin)
  final cps = [
    ['Poste démo - Carrefour Ndokoti', 4.0335, 9.7260, 'police'],
    ['Poste démo - Sortie Bonabéri', 4.0725, 9.6820, 'gendarmerie'],
    ['Poste démo - Pont du Wouri', 4.0600, 9.7050, 'police'],
    ['Péage démo - Yassa', 3.9900, 9.8100, 'peage'],
    ['Poste démo - Mvan', 3.8100, 11.5180, 'police'],
    ['Poste démo - Nsimalen', 3.7230, 11.5500, 'gendarmerie'],
    ['Poste démo - Ekounou', 3.8040, 11.5480, 'police'],
    ['Péage démo - Sortie Yaoundé / Douala', 3.9400, 11.4600, 'peage'],
  ];
  for (final c in cps) {
    await db.into(db.checkpoints).insert(CheckpointsCompanion.insert(
          name: c[0] as String,
          latitude: c[1] as double,
          longitude: c[2] as double,
          type: Value(c[3] as String),
          source: const Value('demo'),
        ));
  }

  // Historique d'Awa : 3 locations terminées, payées, avec avis → score ~ 80+
  for (var i = 0; i < 3; i++) {
    final start = now.subtract(Duration(days: 120 - i * 30));
    final b = await db.into(db.bookings).insert(BookingsCompanion.insert(
          clientId: awa,
          vehicleId: vIds[3 + i],
          startDate: start,
          endDate: start.add(const Duration(days: 3)),
          amount: 3 * (data[3 + i][4] as int),
          status: const Value('completed'),
        ));
    await db.into(db.cautions).insert(CautionsCompanion.insert(
        bookingId: b, totalAmount: 80000, paidAmount: const Value(80000), status: const Value('released')));
    await db.into(db.payments).insert(PaymentsCompanion.insert(
          bookingId: b,
          type: 'rental',
          amount: 3 * (data[3 + i][4] as int),
          status: const Value('paid'),
          provider: const Value('MTN MoMo'),
          reference: Value('MTN-DEMO-$b'),
          paidAt: Value(start),
        ));
    await db.into(db.reviews).insert(ReviewsCompanion.insert(
        bookingId: b,
        authorId: owner1,
        targetType: 'profile',
        targetId: awa,
        rating: 5,
        comment: const Value('Client ponctuelle, véhicule rendu propre.')));
    await db.into(db.reviews).insert(ReviewsCompanion.insert(
        bookingId: b,
        authorId: awa,
        targetType: 'vehicle',
        targetId: vIds[3 + i],
        rating: 4 + (i % 2),
        comment: const Value('Très bon véhicule, remise des clés rapide.')));
  }

  await db.into(db.reviews).insert(ReviewsCompanion.insert(
      bookingId: 1, authorId: awa, targetType: 'driver', targetId: dIds[0], rating: 5, comment: const Value('Chauffeur courtois.')));

  // Scores initiaux
  final scoreRepo = ScoreRepository(db);
  for (final id in [owner1, owner2, awa, brice]) {
    await scoreRepo.refresh(id);
  }

  await pushNotif0(db, awa, 'Bienvenue sur Vroom', 'Parcourez Le Rail et réservez votre premier véhicule.');
  await pushNotif0(db, brice, 'Bienvenue sur Vroom', 'Complétez votre KYC pour pouvoir réserver.');
}

Future<void> pushNotif0(AppDatabase db, int profileId, String title, String body) async {
  await db.into(db.appNotifications).insert(
      AppNotificationsCompanion.insert(profileId: profileId, title: title, body: Value(body)));
}
