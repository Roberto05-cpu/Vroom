#!/usr/bin/env bash
# Mobilo : installation (à lancer UNE fois, internet requis)
set -e
flutter create . --platforms=web,android --project-name mobilo --org cm.mobilo
flutter pub get
dart run tool/post_setup.dart
dart run build_runner build --delete-conflicting-outputs
echo; echo "=== Installation terminée. Lancez ./run_web.sh ou ./run_android.sh ==="
