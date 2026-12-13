import 'package:drift/drift.dart';

@DataClassName('Profile')
class Profiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fullName => text()();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  // client | owner | admin
  TextColumn get role => text().withDefault(const Constant('client'))();
  // none | pending | approved | rejected
  TextColumn get kycStatus => text().withDefault(const Constant('none'))();
  BlobColumn get cniImage => blob().nullable()();
  BlobColumn get licenseImage => blob().nullable()();
  BlobColumn get selfieImage => blob().nullable()();
  // rapport d'analyse automatique (ML Kit) pour l'admin
  TextColumn get kycReport => text().withDefault(const Constant(''))();
  IntColumn get score => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Vehicle')
class Vehicles extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get ownerId => integer()();
  TextColumn get brand => text()();
  TextColumn get model => text()();
  TextColumn get plate => text().withDefault(const Constant(''))();
  IntColumn get year => integer().withDefault(const Constant(2020))();
  // city | sedan | suv | pickup | van
  TextColumn get category => text().withDefault(const Constant('sedan'))();
  IntColumn get bodyColor => integer().withDefault(const Constant(0xFF2B2B2B))();
  IntColumn get pricePerDay => integer()();
  TextColumn get city => text().withDefault(const Constant('Douala'))();
  IntColumn get seats => integer().withDefault(const Constant(5))();
  TextColumn get transmission => text().withDefault(const Constant('Manuelle'))();
  TextColumn get fuel => text().withDefault(const Constant('Essence'))();
  TextColumn get description => text().withDefault(const Constant(''))();
  // available | maintenance
  TextColumn get status => text().withDefault(const Constant('available'))();
  BoolColumn get rainReady => boolean().withDefault(const Constant(false))();
  BoolColumn get driverAvailable => boolean().withDefault(const Constant(true))();
  BlobColumn get photo => blob().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Booking')
class Bookings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get clientId => integer()();
  IntColumn get vehicleId => integer()();
  IntColumn get driverId => integer().nullable()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  // pending | confirmed | active | completed | cancelled | dispute | resolved
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get amount => integer()();
  BoolColumn get withDriver => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Payment')
class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookingId => integer()();
  // rental | caution
  TextColumn get type => text()();
  IntColumn get amount => integer()();
  // pending | paid | failed | refunded
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get provider => text().withDefault(const Constant(''))();
  TextColumn get reference => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get paidAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Caution')
class Cautions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookingId => integer()();
  IntColumn get totalAmount => integer()();
  IntColumn get paidAmount => integer().withDefault(const Constant(0))();
  IntColumn get installments => integer().withDefault(const Constant(1))();
  // pending | held | released | withheld
  TextColumn get status => text().withDefault(const Constant('pending'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Inspection')
class Inspections extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookingId => integer()();
  // before | after
  TextColumn get kind => text()();
  // JSON {slot: base64}
  TextColumn get photosJson => text().withDefault(const Constant('{}'))();
  TextColumn get signatureJson => text().withDefault(const Constant('[]'))();
  TextColumn get signatureHash => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get gpsLabel => text().withDefault(const Constant(''))();
  BoolColumn get validated => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Driver')
class Drivers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fullName => text()();
  TextColumn get licenseNo => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get city => text().withDefault(const Constant('Douala'))();
  IntColumn get pricePerDay => integer().withDefault(const Constant(15000))();
  // pending | verified | rejected
  TextColumn get verificationStatus => text().withDefault(const Constant('pending'))();
  RealColumn get ratingAvg => real().withDefault(const Constant(0))();
  IntColumn get ratingCount => integer().withDefault(const Constant(0))();
}

@DataClassName('Review')
class Reviews extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookingId => integer()();
  IntColumn get authorId => integer()();
  // profile | driver | vehicle
  TextColumn get targetType => text()();
  IntColumn get targetId => integer()();
  IntColumn get rating => integer()();
  TextColumn get comment => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Checkpoint')
class Checkpoints extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  // police | gendarmerie | peage | douane
  TextColumn get type => text().withDefault(const Constant('police'))();
  TextColumn get requiredDocs => text().withDefault(const Constant('CNI, Permis, Carte grise, Assurance'))();
  TextColumn get source => text().withDefault(const Constant('admin'))();
}

@DataClassName('AuditLog')
class AuditLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get actorId => integer().nullable()();
  TextColumn get action => text()();
  TextColumn get entity => text()();
  IntColumn get entityId => integer().nullable()();
  TextColumn get details => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('AppNotification')
class AppNotifications extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get profileId => integer()();
  TextColumn get title => text()();
  TextColumn get body => text().withDefault(const Constant(''))();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
