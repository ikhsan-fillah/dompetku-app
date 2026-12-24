import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/widgets/dune/dune_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('matriks kaca', () {
    test('saturate 1 dan brightness 1 tidak mengubah warna', () {
      final m = duneGlassMatrix(saturate: 1, brightness: 1);
      expect(m.length, 20);
      for (var row = 0; row < 3; row++) {
        for (var col = 0; col < 3; col++) {
          expect(m[row * 5 + col], closeTo(row == col ? 1 : 0, 1e-9));
        }
      }
    });

    test('brightness mengalikan tiap saluran, alpha tetap', () {
      final m = duneGlassMatrix(saturate: 1, brightness: 0.78);
      expect(m[0], closeTo(0.78, 1e-9));
      expect(m[6], closeTo(0.78, 1e-9));
      expect(m[12], closeTo(0.78, 1e-9));
      expect(m[18], 1);
    });

    test('saturate 0 membuat abu-abu: tiap baris sama', () {
      final m = duneGlassMatrix(saturate: 0, brightness: 1);
      for (var row = 1; row < 3; row++) {
        for (var col = 0; col < 3; col++) {
          expect(m[row * 5 + col], closeTo(m[col], 1e-9));
        }
      }
    });

    test('abu-abu tetap abu-abu pada saturate 1,3', () {
      final m = duneGlassMatrix(saturate: 1.3, brightness: 1);
      for (var row = 0; row < 3; row++) {
        expect(m[row * 5] + m[row * 5 + 1] + m[row * 5 + 2], closeTo(1, 1e-9));
      }
    });
  });

  for (final isDay in [false, true]) {
    testWidgets('DuneGlass ${isDay ? 'Siang' : 'Malam'} memakai blur + warna', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: isDay ? DuneTheme.day : DuneTheme.night,
          home: const Scaffold(body: DuneGlass(child: Text('isi'))),
        ),
      );
      final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      final text = filter.filter.toString();
      expect(text, contains('ColorFilter'));
      expect(text, contains('blur'));
      final tokens = isDay ? DuneTokens.day : DuneTokens.night;
      expect(tokens.glassSaturate, greaterThan(1));
    });
  }
}
