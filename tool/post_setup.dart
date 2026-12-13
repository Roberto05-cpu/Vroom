// Exécuté par setup.bat / setup.sh après `flutter create` et `flutter pub get`.
//  1) ajoute la permission INTERNET à Android (tuiles OpenStreetMap)
//  2) télécharge sqlite3.wasm et drift_worker.js (versions lues dans pubspec.lock) pour le Web
import 'dart:io';

String? _lockVersion(String lock, String pkg) {
  final m = RegExp('^  $pkg:\\n(?:    .*\\n)*?    version: "([^"]+)"', multiLine: true).firstMatch(lock);
  return m?.group(1);
}

Future<bool> _download(String url, String dest) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(Uri.parse(url));
    final res = await req.close();
    if (res.statusCode != 200) {
      await res.drain<void>();
      return false;
    }
    final file = File(dest);
    await file.parent.create(recursive: true);
    final sink = file.openWrite();
    await res.pipe(sink);
    return true;
  } catch (_) {
    return false;
  } finally {
    client.close();
  }
}

Future<void> main() async {
  // 1) Android
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (manifest.existsSync()) {
    var s = manifest.readAsStringSync();
    if (!s.contains('android.permission.INTERNET')) {
      s = s.replaceFirst('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application');
      manifest.writeAsStringSync(s);
      print('✔ Permission INTERNET ajoutée à AndroidManifest.xml');
    }
    s = manifest.readAsStringSync();
    if (s.contains('android:label="mobilo"') || s.contains('android:label="Mobilo"')) {
      s = s.replaceAll(RegExp(r'android:label="mobilo"', caseSensitive: false), 'android:label="Vroom"');
      manifest.writeAsStringSync(s);
    }
  }

  // 2) Web
  final lockFile = File('pubspec.lock');
  if (!lockFile.existsSync()) {
    print('pubspec.lock introuvable : lancez d\'abord `flutter pub get`.');
    exit(1);
  }
  final lock = lockFile.readAsStringSync();
  final drift = _lockVersion(lock, 'drift');
  final sqlite = _lockVersion(lock, 'sqlite3');
  print('drift $drift · sqlite3 $sqlite');

  if (drift != null) {
    final ok = await _download('https://github.com/simolus3/drift/releases/download/drift-$drift/drift_worker.js', 'web/drift_worker.js');
    print(ok ? '✔ web/drift_worker.js' : '✘ drift_worker.js : téléchargement impossible (voir README, section Dépannage)');
  }
  if (sqlite != null) {
    final ok = await _download('https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-$sqlite/sqlite3.wasm', 'web/sqlite3.wasm');
    print(ok ? '✔ web/sqlite3.wasm' : '✘ sqlite3.wasm : téléchargement impossible (voir README, section Dépannage)');
  }
}
