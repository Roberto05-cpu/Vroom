class ScanResult {
  final bool supported;
  final String text;
  final int faces;
  const ScanResult({this.supported = false, this.text = '', this.faces = 0});

  /// Premier numéro de 8 à 12 chiffres trouvé (n° de CNI / de permis, indicatif).
  String? get idNumber => RegExp(r'\b\d{8,12}\b').firstMatch(text)?.group(0);

  String summary(String kind) {
    if (!supported) return '$kind : analyse auto indisponible (Web) → validation manuelle';
    final parts = <String>[];
    if (kind != 'Selfie') {
      parts.add(text.trim().isEmpty ? 'aucun texte lisible' : 'texte lu (${text.trim().length} car.)');
      if (idNumber != null) parts.add('n° ${idNumber!}');
    }
    parts.add(faces == 0 ? 'aucun visage' : faces == 1 ? '1 visage' : '$faces visages');
    return '$kind : ${parts.join(' · ')}';
  }

  /// true si le résultat est jugé exploitable.
  bool ok(String kind) => !supported || (kind == 'Selfie' ? faces == 1 : text.trim().length > 15);
}
