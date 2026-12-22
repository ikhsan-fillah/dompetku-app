import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dune_tokens.dart';

abstract final class DuneTheme {
  static const fontFamily = 'DuneManrope';

  static final ThemeData night = _build(DuneTokens.night);
  static final ThemeData day = _build(DuneTokens.day);

  static ThemeData _build(DuneTokens tokens) {
    final brightness = tokens.isDay ? Brightness.light : Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: const Color(0xFFE8862F),
            brightness: brightness,
          ).copyWith(
            primary: tokens.accent,
            onPrimary: tokens.background,
            error: tokens.danger,
            surface: tokens.background,
            onSurface: tokens.text,
          ),
      scaffoldBackgroundColor: tokens.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      extensions: [tokens],
    );
  }
}

/// Memasang tema Dune hanya untuk satu halaman. Tema global tetap Tally klasik,
/// supaya halaman yang belum punya versi Dune tidak ikut berubah.
class DuneScope extends StatelessWidget {
  const DuneScope({super.key, required this.isDay, required this.child});

  final bool isDay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDay ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemStatusBarContrastEnforced: false,
          ),
      child: Theme(data: isDay ? DuneTheme.day : DuneTheme.night, child: child),
    );
  }
}

/// Teks tema Dune: satu keluarga huruf, dibedakan lewat ukuran dan ketebalan.
abstract final class DuneText {
  static TextStyle body(
    BuildContext context, {
    double size = 15,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.45,
  }) => TextStyle(
    fontFamily: DuneTheme.fontFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color ?? DuneTokens.of(context).text,
  );

  static TextStyle title(BuildContext context, {double size = 19}) => TextStyle(
    fontFamily: DuneTheme.fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: size * -0.01,
    height: 1.25,
    color: DuneTokens.of(context).text,
  );

  /// Satu angka besar per halaman; angka selebar sama agar tidak bergoyang.
  static TextStyle amount(
    BuildContext context, {
    double size = 48,
    Color? color,
  }) => TextStyle(
    fontFamily: DuneTheme.fontFamily,
    fontSize: size,
    fontWeight: FontWeight.w600,
    letterSpacing: size * -0.035,
    height: 1.04,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: color ?? DuneTokens.of(context).text,
  );
}
