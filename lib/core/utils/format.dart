import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';

String xaf(int v) {
  final neg = v < 0;
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u202F');
    b.write(s[i]);
  }
  return '${neg ? '-' : ''}$b FCFA';
}

String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String sha256Hex(String input) => sha256.convert(utf8.encode(input)).toString();

bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= 900;
bool isPhone(BuildContext c) => MediaQuery.sizeOf(c).width < 600;

const categoryLabels = {
  'city': 'Citadine',
  'sedan': 'Berline',
  'suv': 'SUV',
  'pickup': 'Pick-up',
  'van': 'Minibus',
};

String statusLabel(String s) {
  const m = {
    'pending': 'En attente de paiement',
    'confirmed': 'Confirmée',
    'active': 'En cours',
    'completed': 'Terminée',
    'cancelled': 'Annulée',
    'dispute': 'Litige',
    'resolved': 'Litige clos',
  };
  return m[s] ?? s;
}
