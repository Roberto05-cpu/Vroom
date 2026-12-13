# Vroom — prototype 100 % local (Flutter Web + Android)

Marketplace de location de véhicules (Cameroun). **Aucun serveur** : base SQLite locale via **Drift**
(SQLite natif sur Android, `sqlite3.wasm` sur le Web), paiement Mobile Money **simulé**, KYC **simulé**
(upload + validation admin locale), notifications **locales**, carte **OpenStreetMap** sans clé API.

Frontend inspiré de la vidéo : galerie minimaliste sur fond clair, « Le Rail » avec étiquettes de prix suspendues,
sélecteur de trajets à points cliquables, fiche véhicule flottante (inclinaison interactive), bouton noir « pilule ».

## Prérequis
- Flutter 3.24+ (Dart 3.5+) — https://docs.flutter.dev/get-started/install
- Chrome (Web) et/ou Android Studio + SDK Android (téléphone ou émulateur)
- **Internet uniquement pour l'installation** (téléchargement des paquets et de `sqlite3.wasm`)

## Installation (une seule fois)
Windows : double-clic sur `setup.bat` (ou dans un terminal : `setup.bat`)
macOS / Linux : `./setup.sh`

Le script fait : `flutter create` (génère les dossiers `android/` et `web/`) → `flutter pub get` →
téléchargement de `web/sqlite3.wasm` + `web/drift_worker.js` → `build_runner` (génère le code Drift).

## Lancer
- Web : `run_web.bat` (ou `flutter run -d chrome --no-web-resources-cdn`)
- Android : `run_android.bat` (ou `flutter run`)
- APK : `flutter build apk --release`
- Web statique : `flutter build web` puis servir `build/web` (ex. `python -m http.server`)
  > Le Web stocke la base dans le navigateur (IndexedDB/OPFS) ; changer de navigateur ou vider les données la réinitialise.

## Profils de démonstration
| Profil | Rôle | Usage |
|---|---|---|
| Awa Ngono | Client (KYC validé, score ~80) | Réserver, payer, états des lieux |
| Brice Tchoumi | Client (sans KYC) | Tester le parcours KYC |
| Douala Premium Cars / Yaoundé Auto Services | Loueur | Dashboard, validation des états des lieux |
| Admin Mobilo | Administrateur | Valider KYC, litiges, chauffeurs, checkpoints, audit |

Scénario complet : *Awa* réserve → paie (numéro `6XXXXXXXX`) → état des lieux départ (≥ 3 photos + signature) →
*loueur* valide le départ → *Awa* fait l'état des lieux retour → *loueur* valide : la caution est libérée automatiquement,
le score se met à jour.
Un numéro invalide (ex. `12345`) fait échouer le paiement simulé.

## Structure
```
lib/
  core/        thème, router (go_router), widgets (painter véhicules, rail, signature…), i18n FR/EN
  data/db/     tables Drift (profiles, vehicles, bookings, payments, cautions, inspections,
               drivers, reviews, checkpoints, audit_logs, app_notifications), seed
  data/repositories/repositories.dart   tous les repositories + Mobilo Score + Caution Flex
  features/    home, catalog, vehicle_detail, booking, inspection, kyc, score, driver,
               checkpoints, rain_mode, owner, admin, notifications, auth
tool/post_setup.dart   permission Android + fichiers Web de Drift
```

## Limites assumées
- Visuels des véhicules = silhouettes vectorielles (hors-ligne) ; le loueur peut importer ses propres photos.
- Tuiles OpenStreetMap : nécessitent une connexion (les marqueurs sont locaux).
- Notifications : centre de notifications dans l'app (pas de notification système, non supportée sur Web).
- **ML Kit (OCR + détection de visage)** : actif sur **Android** uniquement (on-device, hors-ligne, sans clé). Sur le Web il est ignoré et le KYC reste upload + validation manuelle par l'admin. ML Kit ne compare pas les visages : l'admin confirme la correspondance.
- Comparaison avant/après = affichage côte à côte (pas de détection de différence d'image).
- Export CSV = copie dans le presse-papiers.

## Dépannage
- **`sqlite3.wasm` / `drift_worker.js` non téléchargés** : téléchargez-les à la main depuis
  https://github.com/simolus3/sqlite3.dart/releases (tag `sqlite3-X.Y.Z`, fichier `sqlite3.wasm`) et
  https://github.com/simolus3/drift/releases (tag `drift-X.Y.Z`, fichier `drift_worker.js`), en prenant les versions
  indiquées dans `pubspec.lock` (`drift`, `sqlite3`), puis placez-les dans `web/`.
- **Erreurs `app_database.g.dart` introuvable** : `dart run build_runner build --delete-conflicting-outputs`.
- **Conflit de versions** : `flutter pub upgrade --major-versions`, puis relancer `build_runner`.
- **Page blanche sur Web** : ouvrez la console du navigateur ; vérifiez la présence de `web/sqlite3.wasm`.
