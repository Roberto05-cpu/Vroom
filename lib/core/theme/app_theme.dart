import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFFF4F3F0);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0B0B0B);
  static const muted = Color(0xFF86857F);
  static const line = Color(0xFFE2E0DA);
  static const accent = Color(0xFFFF4D1A);
  static const ok = Color(0xFF1E7F4F);
  static const warn = Color(0xFFC77700);
  static const bad = Color(0xFFC62828);
}

class T {
  static const _f = 'Inter';
  static const display = TextStyle(fontFamily: _f, fontSize: 60, height: 1.0, fontWeight: FontWeight.w600, letterSpacing: -2.4, color: C.ink);
  static const h1 = TextStyle(fontFamily: _f, fontSize: 34, height: 1.1, fontWeight: FontWeight.w600, letterSpacing: -1.2, color: C.ink);
  static const h2 = TextStyle(fontFamily: _f, fontSize: 24, height: 1.15, fontWeight: FontWeight.w600, letterSpacing: -0.6, color: C.ink);
  static const title = TextStyle(fontFamily: _f, fontSize: 17, height: 1.25, fontWeight: FontWeight.w600, color: C.ink);
  static const body = TextStyle(fontFamily: _f, fontSize: 15, height: 1.5, color: C.ink);
  static const small = TextStyle(fontFamily: _f, fontSize: 13, height: 1.4, color: C.muted);
  static const caption = TextStyle(fontFamily: _f, fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: 1.5, color: C.muted);
  static const price = TextStyle(fontFamily: _f, fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.5, color: C.ink);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: C.ink, brightness: Brightness.light).copyWith(
      primary: C.ink,
      onPrimary: C.white,
      secondary: C.accent,
      surface: C.white,
      onSurface: C.ink,
    ),
    dividerColor: C.line,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
}

InputDecoration dec(String label, {String? hint, Widget? prefix}) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefix,
    filled: true,
    fillColor: C.white,
    labelStyle: T.small,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: b(C.line),
    focusedBorder: b(C.ink),
    border: b(C.line),
  );
}
