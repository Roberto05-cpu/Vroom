// Sélection automatique : version ML Kit sur Android/iOS, version neutre sur le Web.
export 'scan_result.dart';
export 'kyc_scanner_stub.dart' if (dart.library.io) 'kyc_scanner_io.dart';
