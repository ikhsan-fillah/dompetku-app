import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/dune/dune_recede.dart';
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
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // Kaca ringan yang sudah dicampur ke latar: yang hampir bening membuat
        // isian menyatu dengan apa pun di baliknya.
        fillColor: Color.alphaBlend(tokens.panelTop, tokens.background),
        hintStyle: TextStyle(color: tokens.textMuted),
        labelStyle: TextStyle(color: tokens.textMuted),
        prefixIconColor: tokens.textMuted,
        suffixIconColor: tokens.textMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: _field(tokens.controlRim, 1),
        enabledBorder: _field(tokens.controlRim, 1),
        focusedBorder: _field(tokens.accent, 2),
        errorBorder: _field(tokens.danger, 1),
        focusedErrorBorder: _field(tokens.danger, 2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Color(0xFFFFF6E8)),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.earn
              : tokens.isDay
              ? const Color(0xFF8E7656)
              : const Color(0xFF3A2D25),
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : tokens.textMuted,
        ),
      ),
    );
  }

  static OutlineInputBorder _field(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );
}

/// Memasang tema Dune hanya untuk satu halaman. Tema global tetap Tally klasik,
/// supaya halaman yang belum punya versi Dune tidak ikut berubah.
class DuneScope extends StatelessWidget {
  const DuneScope({
    super.key,
    required this.isDay,
    required this.child,
    this.recede = true,
  });

  final bool isDay;
  final Widget child;

  /// Halaman ikut mundur saat lembar bawah Dune terbuka di atasnya (W09).
  /// Matikan bila induknya sudah memasang `DuneRecedeHost` sendiri.
  final bool recede;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDay ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemStatusBarContrastEnforced: false,
          ),
      child: Theme(
        data: isDay ? DuneTheme.day : DuneTheme.night,
        child: recede ? DuneRecedeHost(child: child) : child,
      ),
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

  /// Nama app di Splash.
  static TextStyle brand({double size = 40}) => TextStyle(
    fontFamily: 'DuneDisplay',
    fontSize: size,
    letterSpacing: size * 0.34,
    height: 1.1,
    color: const Color(0xFFF6E7CC),
  );

  /// Kalimat pendek bergaya kisah, misalnya di bawah saldo.
  static TextStyle tale(BuildContext context, {double size = 17}) => TextStyle(
    fontFamily: 'DuneSerif',
    fontStyle: FontStyle.italic,
    fontSize: size,
    height: 1.25,
    color: DuneTokens.of(context).textSoft,
  );
}
