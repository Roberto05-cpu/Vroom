import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

// ───────────────────────── helpers communs ─────────────────────────

Future<void> logAudit(AppDatabase db,
    {int? actorId, required String action, required String entity, int? entityId, String details = ''}) async {
  await db.into(db.auditLogs).insert(AuditLogsCompanion.insert(
        action: action,
        entity: entity,
        actorId: Value(actorId),
        entityId: Value(entityId),
        details: Value(details),
      ));
}

Future<void> pushNotif(AppDatabase db, int profileId, String title, String body) async {
  await db.into(db.appNotifications).insert(AppNotificationsCompanion.insert(
        profileId: profileId,
        title: title,
        body: Value(body),
      ));
}

String? normalizeCameroonPhone(String raw) {
  var digits = raw.replaceAll(RegExp(r'[\s+\-]'), '');
  if (digits.startsWith('237')) digits = digits.substring(3);
  return RegExp(r'^6\d{8}$').hasMatch(digits) ? digits : null;
}

// ───────────────────────── Score ─────────────────────────

class ScoreItem {
  final String label;
  final int points;
  final int max;
  final String detail;
  const ScoreItem(this.label, this.points, this.max, this.detail);
}

class ScoreBreakdown {
  final List<ScoreItem> items;
  const ScoreBreakdown(this.items);
  int get total => items.fold(0, (a, b) => a + b.points);
}

class CautionRule {
  final int amount;
  final int installments;
  final int discountPct;
  const CautionRule(this.amount, this.installments, this.discountPct);
}

class ScoreRepository {
  ScoreRepository(this.db);
  final AppDatabase db;

  /// Règle de caution flexible : plus le score est haut, plus la caution baisse
  /// et plus le nombre d'échéances autorisées augmente.
  static CautionRule cautionRule(int score, int dailyPrice) {
    final base = math.max(80000, dailyPrice * 4);
    int pct;
    int inst;
    if (score >= 80) {
      pct = 60;
      inst = 3;
    } else if (score >= 60) {
      pct = 40;
      inst = 2;
    } else if (score >= 40) {
      pct = 20;
      inst = 2;
    } else {
      pct = 0;
      inst = 1;
    }
    final amount = ((base * (100 - pct) / 100) / 1000).round() * 1000;
    return CautionRule(amount, inst, pct);
  }

  Future<ScoreBreakdown> compute(int profileId) async {
    final p = await (db.select(db.profiles)..where((t) => t.id.equals(profileId))).getSingleOrNull();
    if (p == null) return const ScoreBreakdown([]);

    final kycPts = p.kycStatus == 'approved' ? 25 : 0;
    final kycDetail = switch (p.kycStatus) {
      'approved' => 'KYC validé par un administrateur.',
      'pending' => 'KYC soumis, en attente de validation.',
      'rejected' => 'KYC rejeté : refaites la procédure.',
      _ => 'KYC non effectué.',
    };

    final days = DateTime.now().difference(p.createdAt).inDays;
    final agePts = math.min(10, days ~/ 18);

    final done = await (db.select(db.bookings)
          ..where((b) => b.clientId.equals(profileId) & b.status.equals('completed')))
        .get();
    final donePts = math.min(30, done.length * 6);

    final q = db.select(db.payments).join([
      innerJoin(db.bookings, db.bookings.id.equalsExp(db.payments.bookingId)),
    ])
      ..where(db.bookings.clientId.equals(profileId));
    final pays = (await q.get()).map((r) => r.readTable(db.payments)).toList();
    final paid = pays.where((x) => x.status == 'paid').length;
    final failed = pays.where((x) => x.status == 'failed').length;
    final payPts = (paid + failed) == 0 ? 0 : ((paid / (paid + failed)) * 20).round();

    final revs = await (db.select(db.reviews)
          ..where((r) => r.targetType.equals('profile') & r.targetId.equals(profileId)))
        .get();
    final avg = revs.isEmpty ? 0.0 : revs.map((r) => r.rating).reduce((a, b) => a + b) / revs.length;
    final revPts = (avg / 5 * 15).round();

    return ScoreBreakdown([
      ScoreItem('KYC complet et validé', kycPts, 25, kycDetail),
      ScoreItem('Ancienneté du compte', agePts, 10, 'Compte créé il y a $days jour(s). 1 point toutes les 18 jours, max 10.'),
      ScoreItem('Locations terminées sans litige', donePts, 30, '${done.length} location(s) terminée(s). 6 points par location, max 30.'),
      ScoreItem('Paiements réalisés', payPts, 20, '$paid paiement(s) réussi(s), $failed échoué(s).'),
      ScoreItem('Note moyenne des loueurs', revPts, 15,
          revs.isEmpty ? 'Aucun avis reçu pour le moment.' : 'Moyenne ${avg.toStringAsFixed(1)}/5 sur ${revs.length} avis.'),
    ]);
  }

  Future<int> refresh(int profileId) async {
    final b = await compute(profileId);
    await (db.update(db.profiles)..where((t) => t.id.equals(profileId)))
        .write(ProfilesCompanion(score: Value(b.total)));
    return b.total;
  }
}

// ───────────────────────── Profils / KYC ─────────────────────────

class ProfileRepository {
  ProfileRepository(this.db) : _score = ScoreRepository(db);
  final AppDatabase db;
  final ScoreRepository _score;

  Stream<List<Profile>> watchAll() => (db.select(db.profiles)..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();
  Stream<Profile?> watchById(int id) =>
      (db.select(db.profiles)..where((t) => t.id.equals(id))).watchSingleOrNull();
  Future<Profile?> getById(int id) =>
      (db.select(db.profiles)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> create({required String name, required String phone, String email = '', String role = 'client'}) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Le nom complet est obligatoire.');
    }
    final normalizedPhone = normalizeCameroonPhone(phone);
    if (normalizedPhone == null) {
      throw ArgumentError.value(phone, 'phone', 'Numéro camerounais invalide.');
    }
    if (role != 'client' && role != 'owner') {
      throw ArgumentError.value(role, 'role', 'Rôle de profil invalide.');
    }
    return db.transaction(() async {
      final id = await db.into(db.profiles).insert(ProfilesCompanion.insert(
            fullName: normalizedName,
            phone: Value(normalizedPhone),
            email: Value(email),
            role: Value(role),
          ));
      await logAudit(db, actorId: id, action: 'profile.create', entity: 'profile', entityId: id);
      return id;
    });
  }

  Future<void> submitKyc(int id, Uint8List cni, Uint8List license, Uint8List selfie, {String report = ''}) async {
    await (db.update(db.profiles)..where((t) => t.id.equals(id))).write(ProfilesCompanion(
      kycStatus: const Value('pending'),
      cniImage: Value(cni),
      licenseImage: Value(license),
      selfieImage: Value(selfie),
      kycReport: Value(report),
    ));
    await logAudit(db, actorId: id, action: 'kyc.submit', entity: 'profile', entityId: id, details: report);
    final admins = await (db.select(db.profiles)..where((t) => t.role.equals('admin'))).get();
    for (final a in admins) {
      await pushNotif(db, a.id, 'Nouveau KYC à valider', 'Un utilisateur a soumis ses documents.');
    }
  }

  Future<void> decideKyc(int adminId, int profileId, bool approved) async {
    await (db.update(db.profiles)..where((t) => t.id.equals(profileId)))
        .write(ProfilesCompanion(kycStatus: Value(approved ? 'approved' : 'rejected')));
    await logAudit(db,
        actorId: adminId, action: approved ? 'kyc.approve' : 'kyc.reject', entity: 'profile', entityId: profileId);
    await pushNotif(db, profileId, approved ? 'KYC validé' : 'KYC rejeté',
        approved ? 'Votre identité est vérifiée. Votre Vroom Score augmente.' : 'Vos documents ont été refusés. Merci de les renvoyer.');
    await _score.refresh(profileId);
  }
}

// ───────────────────────── Véhicules ─────────────────────────

class VehicleRepository {
  VehicleRepository(this.db);
  final AppDatabase db;

  Stream<List<Vehicle>> watchAll() =>
      (db.select(db.vehicles)..orderBy([(t) => OrderingTerm.asc(t.pricePerDay)])).watch();
  Stream<Vehicle?> watchById(int id) =>
      (db.select(db.vehicles)..where((t) => t.id.equals(id))).watchSingleOrNull();
  Future<Vehicle?> getById(int id) =>
      (db.select(db.vehicles)..where((t) => t.id.equals(id))).getSingleOrNull();
  Stream<List<Vehicle>> watchByOwner(int ownerId) =>
      (db.select(db.vehicles)..where((t) => t.ownerId.equals(ownerId))).watch();

  Future<int> save(VehiclesCompanion c) => db.into(db.vehicles).insertOnConflictUpdate(c);
  Future<void> delete(int id) async {
    await (db.delete(db.vehicles)..where((t) => t.id.equals(id))).go();
  }
}

// ───────────────────────── Réservations ─────────────────────────

class BookingView {
  final Booking booking;
  final Vehicle vehicle;
  final Profile client;
  const BookingView(this.booking, this.vehicle, this.client);
}

class BookingRepository {
  BookingRepository(this.db) : _score = ScoreRepository(db);
  final AppDatabase db;
  final ScoreRepository _score;

  Stream<List<BookingView>> _watch({Expression<bool>? where}) {
    final q = db.select(db.bookings).join([
      innerJoin(db.vehicles, db.vehicles.id.equalsExp(db.bookings.vehicleId)),
      innerJoin(db.profiles, db.profiles.id.equalsExp(db.bookings.clientId)),
    ]);
    if (where != null) q.where(where);
    q.orderBy([OrderingTerm.desc(db.bookings.createdAt)]);
    return q.watch().map((rows) => rows
        .map((r) => BookingView(r.readTable(db.bookings), r.readTable(db.vehicles), r.readTable(db.profiles)))
        .toList());
  }

  Stream<List<BookingView>> watchAll() => _watch();
  Stream<List<BookingView>> watchForClient(int clientId) => _watch(where: db.bookings.clientId.equals(clientId));
  Stream<List<BookingView>> watchForOwner(int ownerId) => _watch(where: db.vehicles.ownerId.equals(ownerId));
  Stream<BookingView?> watchById(int id) =>
      _watch(where: db.bookings.id.equals(id)).map((l) => l.isEmpty ? null : l.first);

  Future<bool> isFree(int vehicleId, DateTime s, DateTime e) async {
    final rows = await (db.select(db.bookings)
          ..where((b) => b.vehicleId.equals(vehicleId) & b.status.isIn(['pending', 'confirmed', 'active'])))
        .get();
    return !rows.any((b) => s.isBefore(b.endDate) && e.isAfter(b.startDate));
  }

  Future<int> create({
    required Profile client,
    required Vehicle vehicle,
    required DateTime start,
    required int days,
    Driver? driver,
  }) async {
    final end = start.add(Duration(days: days));
    final perDay = vehicle.pricePerDay + (driver?.pricePerDay ?? 0);
    final id = await db.into(db.bookings).insert(BookingsCompanion.insert(
          clientId: client.id,
          vehicleId: vehicle.id,
          startDate: start,
          endDate: end,
          amount: perDay * days,
          driverId: Value(driver?.id),
          withDriver: Value(driver != null),
        ));
    final rule = ScoreRepository.cautionRule(client.score, vehicle.pricePerDay);
    await db.into(db.cautions).insert(CautionsCompanion.insert(
          bookingId: id,
          totalAmount: rule.amount,
          installments: Value(rule.installments),
        ));
    await logAudit(db, actorId: client.id, action: 'booking.create', entity: 'booking', entityId: id);
    await pushNotif(db, vehicle.ownerId, 'Nouvelle réservation',
        '${client.fullName} a réservé ${vehicle.brand} ${vehicle.model} (${days}j).');
    return id;
  }

  Future<void> setStatus(int id, String status, {int? actorId}) async {
    await (db.update(db.bookings)..where((b) => b.id.equals(id))).write(BookingsCompanion(status: Value(status)));
    await logAudit(db, actorId: actorId, action: 'booking.$status', entity: 'booking', entityId: id);
  }

  Future<void> cancel(BookingView v, int actorId) async {
    await setStatus(v.booking.id, 'cancelled', actorId: actorId);
    final c = await (db.select(db.cautions)..where((t) => t.bookingId.equals(v.booking.id))).getSingleOrNull();
    if (c != null && c.status == 'held') {
      await (db.update(db.cautions)..where((t) => t.id.equals(c.id)))
          .write(CautionsCompanion(status: const Value('released'), updatedAt: Value(DateTime.now())));
    }
    await pushNotif(db, v.vehicle.ownerId, 'Réservation annulée', 'Réservation #${v.booking.id} annulée par le client.');
  }

  /// Litige tranché par l'admin.
  Future<void> resolveDispute(int adminId, BookingView v, {required bool releaseCaution}) async {
    await setStatus(v.booking.id, 'resolved', actorId: adminId);
    await (db.update(db.cautions)..where((t) => t.bookingId.equals(v.booking.id))).write(CautionsCompanion(
        status: Value(releaseCaution ? 'released' : 'withheld'), updatedAt: Value(DateTime.now())));
    await logAudit(db,
        actorId: adminId,
        action: 'dispute.resolve',
        entity: 'booking',
        entityId: v.booking.id,
        details: releaseCaution ? 'caution restituée' : 'caution retenue');
    await pushNotif(db, v.client.id, 'Litige clos',
        releaseCaution ? 'Votre caution a été restituée.' : 'Une retenue a été appliquée sur votre caution.');
    await pushNotif(db, v.vehicle.ownerId, 'Litige clos', 'Décision rendue pour la réservation #${v.booking.id}.');
    await _score.refresh(v.client.id);
  }
}

// ───────────────────────── Paiements (mock) ─────────────────────────

class PaymentRepository {
  PaymentRepository(this.db);
  final AppDatabase db;

  Stream<List<Payment>> watchForBooking(int bookingId) => (db.select(db.payments)
        ..where((t) => t.bookingId.equals(bookingId))
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();

  static String? normalizePhone(String raw) => normalizeCameroonPhone(raw);

  Future<void> _record(int bookingId, String type, int amount, bool ok, String provider, String ref, String phone) async {
    await db.into(db.payments).insert(PaymentsCompanion.insert(
          bookingId: bookingId,
          type: type,
          amount: amount,
          status: Value(ok ? 'paid' : 'failed'),
          provider: Value(provider),
          reference: Value(ref),
          phone: Value(phone),
          dueAt: Value(DateTime.now()),
          paidAt: Value(ok ? DateTime.now() : null),
        ));
  }

  /// Simule un paiement Mobile Money : location + 1ère échéance de caution.
  /// Réussit si le numéro est un mobile camerounais valide (9 chiffres, commence par 6).
  Future<bool> payBooking({
    required BookingView view,
    required Caution caution,
    required String provider,
    required String phone,
  }) async {
    await Future.delayed(const Duration(milliseconds: 1600));
    final p = normalizePhone(phone);
    final ok = p != null;
    final ref = '${provider == 'MTN MoMo' ? 'MTN' : 'OM'}-${DateTime.now().millisecondsSinceEpoch}';
    final first = (caution.totalAmount / caution.installments).ceil();
    await _record(view.booking.id, 'rental', view.booking.amount, ok, provider, ref, p ?? phone);
    await _record(view.booking.id, 'caution', first, ok, provider, ref, p ?? phone);
    if (ok) {
      await (db.update(db.bookings)..where((b) => b.id.equals(view.booking.id)))
          .write(const BookingsCompanion(status: Value('confirmed')));
      await (db.update(db.cautions)..where((c) => c.id.equals(caution.id))).write(CautionsCompanion(
          paidAmount: Value(first), status: const Value('held'), updatedAt: Value(DateTime.now())));
      await logAudit(db,
          actorId: view.client.id,
          action: 'payment.paid',
          entity: 'booking',
          entityId: view.booking.id,
          details: '$provider $ref (sandbox)');
      await pushNotif(db, view.client.id, 'Paiement confirmé', 'Réservation #${view.booking.id} confirmée (simulation).');
      await pushNotif(db, view.vehicle.ownerId, 'Réservation payée', 'Réservation #${view.booking.id} confirmée.');
    } else {
      await logAudit(db, actorId: view.client.id, action: 'payment.failed', entity: 'booking', entityId: view.booking.id);
    }
    return ok;
  }

  Future<bool> payNextInstallment({required Caution caution, required String provider, required String phone}) async {
    await Future.delayed(const Duration(milliseconds: 1200));
    final p = normalizePhone(phone);
    final ok = p != null;
    final per = (caution.totalAmount / caution.installments).ceil();
    final amount = math.min(per, caution.totalAmount - caution.paidAmount);
    final ref = 'INS-${DateTime.now().millisecondsSinceEpoch}';
    await _record(caution.bookingId, 'caution', amount, ok, provider, ref, p ?? phone);
    if (ok) {
      await (db.update(db.cautions)..where((c) => c.id.equals(caution.id)))
          .write(CautionsCompanion(paidAmount: Value(caution.paidAmount + amount), updatedAt: Value(DateTime.now())));
    }
    return ok;
  }
}

// ───────────────────────── Caution ─────────────────────────

class CautionRepository {
  CautionRepository(this.db);
  final AppDatabase db;

  Stream<Caution?> watchForBooking(int bookingId) =>
      (db.select(db.cautions)..where((t) => t.bookingId.equals(bookingId))).watchSingleOrNull();
}

// ───────────────────────── États des lieux ─────────────────────────

class InspectionRepository {
  InspectionRepository(this.db) : _score = ScoreRepository(db);
  final AppDatabase db;
  final ScoreRepository _score;

  Stream<List<Inspection>> watchForBooking(int bookingId) => (db.select(db.inspections)
        ..where((t) => t.bookingId.equals(bookingId))
        ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
      .watch();

  static Map<String, Uint8List> decodePhotos(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return m.map((k, v) => MapEntry(k, base64Decode(v as String)));
  }

  Future<void> save({
    required int bookingId,
    required int actorId,
    required String kind,
    required Map<String, Uint8List> photos,
    required String signatureJson,
    required String notes,
    required String gpsLabel,
  }) async {
    final stamp = DateTime.now().toIso8601String();
    final photoHashes = photos.entries
        .map((e) => '${e.key}:${sha256.convert(e.value).toString().substring(0, 12)}')
        .join('|');
    final hash = sha256
        .convert(utf8.encode('$signatureJson|$stamp|$photoHashes|$bookingId|$kind'))
        .toString();
    final id = await db.into(db.inspections).insert(InspectionsCompanion.insert(
          bookingId: bookingId,
          kind: kind,
          photosJson: Value(jsonEncode(photos.map((k, v) => MapEntry(k, base64Encode(v))))),
          signatureJson: Value(signatureJson),
          signatureHash: Value(hash),
          notes: Value(notes),
          gpsLabel: Value(gpsLabel),
        ));
    if (kind == 'before') {
      await (db.update(db.bookings)..where((b) => b.id.equals(bookingId)))
          .write(const BookingsCompanion(status: Value('active')));
    }
    await logAudit(db,
        actorId: actorId, action: 'inspection.$kind', entity: 'inspection', entityId: id, details: 'sha256=$hash');
  }

  /// Le loueur valide l'état des lieux. Au retour : clôture + restitution automatique de la caution.
  Future<void> validate(Inspection i, BookingView v, int ownerId) async {
    await (db.update(db.inspections)..where((t) => t.id.equals(i.id)))
        .write(const InspectionsCompanion(validated: Value(true)));
    await logAudit(db, actorId: ownerId, action: 'inspection.validate', entity: 'inspection', entityId: i.id);
    if (i.kind == 'after') {
      await (db.update(db.bookings)..where((b) => b.id.equals(v.booking.id)))
          .write(const BookingsCompanion(status: Value('completed')));
      await (db.update(db.cautions)..where((c) => c.bookingId.equals(v.booking.id)))
          .write(CautionsCompanion(status: const Value('released'), updatedAt: Value(DateTime.now())));
      await pushNotif(db, v.client.id, 'Caution restituée', 'Retour validé : votre caution est libérée.');
      await _score.refresh(v.client.id);
    } else {
      await pushNotif(db, v.client.id, 'État des lieux validé', 'Le loueur a validé l\'état des lieux de départ.');
    }
  }

  Future<void> flagDispute(BookingView v, int ownerId, String reason) async {
    await (db.update(db.bookings)..where((b) => b.id.equals(v.booking.id)))
        .write(const BookingsCompanion(status: Value('dispute')));
    await logAudit(db,
        actorId: ownerId, action: 'dispute.open', entity: 'booking', entityId: v.booking.id, details: reason);
    final admins = await (db.select(db.profiles)..where((t) => t.role.equals('admin'))).get();
    for (final a in admins) {
      await pushNotif(db, a.id, 'Litige ouvert', 'Réservation #${v.booking.id} : $reason');
    }
    await pushNotif(db, v.client.id, 'Litige ouvert', 'Le loueur conteste l\'état du véhicule.');
  }
}

// ───────────────────────── Chauffeurs ─────────────────────────

class DriverRepository {
  DriverRepository(this.db);
  final AppDatabase db;

  Stream<List<Driver>> watchAll() => (db.select(db.drivers)..orderBy([(t) => OrderingTerm.desc(t.ratingAvg)])).watch();
  Future<Driver?> getById(int id) => (db.select(db.drivers)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> setVerification(int adminId, int driverId, String status) async {
    await (db.update(db.drivers)..where((t) => t.id.equals(driverId)))
        .write(DriversCompanion(verificationStatus: Value(status)));
    await logAudit(db, actorId: adminId, action: 'driver.$status', entity: 'driver', entityId: driverId);
  }
}

// ───────────────────────── Avis ─────────────────────────

class ReviewRepository {
  ReviewRepository(this.db) : _score = ScoreRepository(db);
  final AppDatabase db;
  final ScoreRepository _score;

  Stream<List<Review>> watchFor(String type, int id) => (db.select(db.reviews)
        ..where((r) => r.targetType.equals(type) & r.targetId.equals(id))
        ..orderBy([(r) => OrderingTerm.desc(r.createdAt)]))
      .watch();

  Stream<List<Review>> watchForBooking(int bookingId) =>
      (db.select(db.reviews)..where((r) => r.bookingId.equals(bookingId))).watch();

  Future<void> add({
    required int bookingId,
    required int authorId,
    required String targetType,
    required int targetId,
    required int rating,
    String comment = '',
  }) async {
    await db.into(db.reviews).insert(ReviewsCompanion.insert(
          bookingId: bookingId,
          authorId: authorId,
          targetType: targetType,
          targetId: targetId,
          rating: rating,
          comment: Value(comment),
        ));
    if (targetType == 'driver') {
      final all = await (db.select(db.reviews)..where((r) => r.targetType.equals('driver') & r.targetId.equals(targetId))).get();
      final avg = all.map((r) => r.rating).reduce((a, b) => a + b) / all.length;
      await (db.update(db.drivers)..where((d) => d.id.equals(targetId)))
          .write(DriversCompanion(ratingAvg: Value(avg), ratingCount: Value(all.length)));
    }
    if (targetType == 'profile') await _score.refresh(targetId);
  }
}

// ───────────────────────── Checkpoints ─────────────────────────

class CheckpointRepository {
  CheckpointRepository(this.db);
  final AppDatabase db;

  Stream<List<Checkpoint>> watchAll() => db.select(db.checkpoints).watch();
  Future<void> add(int adminId, String name, double lat, double lng, String type, String docs) async {
    final id = await db.into(db.checkpoints).insert(CheckpointsCompanion.insert(
          name: name,
          latitude: lat,
          longitude: lng,
          type: Value(type),
          requiredDocs: Value(docs),
        ));
    await logAudit(db, actorId: adminId, action: 'checkpoint.add', entity: 'checkpoint', entityId: id);
  }

  Future<void> delete(int adminId, int id) async {
    await (db.delete(db.checkpoints)..where((t) => t.id.equals(id))).go();
    await logAudit(db, actorId: adminId, action: 'checkpoint.delete', entity: 'checkpoint', entityId: id);
  }
}

// ───────────────────────── Notifications / Audit ─────────────────────────

class NotificationRepository {
  NotificationRepository(this.db);
  final AppDatabase db;

  Stream<List<AppNotification>> watchFor(int profileId) => (db.select(db.appNotifications)
        ..where((t) => t.profileId.equals(profileId))
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();

  Future<void> markAllRead(int profileId) async {
    await (db.update(db.appNotifications)..where((t) => t.profileId.equals(profileId)))
        .write(const AppNotificationsCompanion(isRead: Value(true)));
  }
}

class AuditRepository {
  AuditRepository(this.db);
  final AppDatabase db;
  Stream<List<AuditLog>> watchAll() =>
      (db.select(db.auditLogs)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])..limit(200)).watch();
}
