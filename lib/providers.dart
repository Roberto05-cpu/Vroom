import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/db/app_database.dart';
import 'data/repositories/repositories.dart';

final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());
final dbProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());

// Repositories
final profileRepoProvider = Provider((ref) => ProfileRepository(ref.watch(dbProvider)));
final vehicleRepoProvider = Provider((ref) => VehicleRepository(ref.watch(dbProvider)));
final bookingRepoProvider = Provider((ref) => BookingRepository(ref.watch(dbProvider)));
final paymentRepoProvider = Provider((ref) => PaymentRepository(ref.watch(dbProvider)));
final cautionRepoProvider = Provider((ref) => CautionRepository(ref.watch(dbProvider)));
final inspectionRepoProvider = Provider((ref) => InspectionRepository(ref.watch(dbProvider)));
final driverRepoProvider = Provider((ref) => DriverRepository(ref.watch(dbProvider)));
final reviewRepoProvider = Provider((ref) => ReviewRepository(ref.watch(dbProvider)));
final checkpointRepoProvider = Provider((ref) => CheckpointRepository(ref.watch(dbProvider)));
final scoreRepoProvider = Provider((ref) => ScoreRepository(ref.watch(dbProvider)));
final notifRepoProvider = Provider((ref) => NotificationRepository(ref.watch(dbProvider)));
final auditRepoProvider = Provider((ref) => AuditRepository(ref.watch(dbProvider)));

// Session locale (aucun serveur : on mémorise simplement l'id du profil choisi)
class SessionNotifier extends StateNotifier<int?> {
  SessionNotifier(this.prefs) : super(prefs.getInt('session'));
  final SharedPreferences prefs;
  void login(int id) {
    prefs.setInt('session', id);
    state = id;
  }

  void logout() {
    prefs.remove('session');
    state = null;
  }
}

final sessionProvider = StateNotifierProvider<SessionNotifier, int?>((ref) => SessionNotifier(ref.watch(prefsProvider)));

class LocaleNotifier extends StateNotifier<String> {
  LocaleNotifier(this.prefs) : super(prefs.getString('lang') ?? 'fr');
  final SharedPreferences prefs;
  void toggle() {
    state = state == 'fr' ? 'en' : 'fr';
    prefs.setString('lang', state);
  }
}

final localeProvider = StateNotifierProvider<LocaleNotifier, String>((ref) => LocaleNotifier(ref.watch(prefsProvider)));

final currentProfileProvider = StreamProvider<Profile?>((ref) {
  final id = ref.watch(sessionProvider);
  if (id == null) return Stream.value(null);
  return ref.watch(profileRepoProvider).watchById(id);
});

// Flux de données
final profilesProvider = StreamProvider<List<Profile>>((ref) => ref.watch(profileRepoProvider).watchAll());
final vehiclesProvider = StreamProvider<List<Vehicle>>((ref) => ref.watch(vehicleRepoProvider).watchAll());
final vehicleProvider =
    StreamProvider.family<Vehicle?, int>((ref, id) => ref.watch(vehicleRepoProvider).watchById(id));
final ownerVehiclesProvider =
    StreamProvider.family<List<Vehicle>, int>((ref, id) => ref.watch(vehicleRepoProvider).watchByOwner(id));
final driversProvider = StreamProvider<List<Driver>>((ref) => ref.watch(driverRepoProvider).watchAll());
final checkpointsProvider = StreamProvider<List<Checkpoint>>((ref) => ref.watch(checkpointRepoProvider).watchAll());

final allBookingsProvider = StreamProvider<List<BookingView>>((ref) => ref.watch(bookingRepoProvider).watchAll());
final clientBookingsProvider =
    StreamProvider.family<List<BookingView>, int>((ref, id) => ref.watch(bookingRepoProvider).watchForClient(id));
final ownerBookingsProvider =
    StreamProvider.family<List<BookingView>, int>((ref, id) => ref.watch(bookingRepoProvider).watchForOwner(id));
final bookingProvider =
    StreamProvider.family<BookingView?, int>((ref, id) => ref.watch(bookingRepoProvider).watchById(id));
final paymentsProvider =
    StreamProvider.family<List<Payment>, int>((ref, id) => ref.watch(paymentRepoProvider).watchForBooking(id));
final cautionProvider =
    StreamProvider.family<Caution?, int>((ref, id) => ref.watch(cautionRepoProvider).watchForBooking(id));
final inspectionsProvider =
    StreamProvider.family<List<Inspection>, int>((ref, id) => ref.watch(inspectionRepoProvider).watchForBooking(id));
final bookingReviewsProvider =
    StreamProvider.family<List<Review>, int>((ref, id) => ref.watch(reviewRepoProvider).watchForBooking(id));
final vehicleReviewsProvider = StreamProvider.family<List<Review>, int>(
    (ref, id) => ref.watch(reviewRepoProvider).watchFor('vehicle', id));

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final id = ref.watch(sessionProvider);
  if (id == null) return Stream.value(const <AppNotification>[]);
  return ref.watch(notifRepoProvider).watchFor(id);
});
final unreadCountProvider = Provider<int>((ref) {
  final l = ref.watch(notificationsProvider).valueOrNull ?? const <AppNotification>[];
  return l.where((n) => !n.isRead).length;
});

final auditProvider = StreamProvider<List<AuditLog>>((ref) => ref.watch(auditRepoProvider).watchAll());

final scoreProvider = FutureProvider.family<ScoreBreakdown, int>((ref, id) async {
  // se recalcule quand le profil change (KYC, etc.)
  ref.watch(currentProfileProvider);
  ref.watch(allBookingsProvider);
  return ref.watch(scoreRepoProvider).compute(id);
});
