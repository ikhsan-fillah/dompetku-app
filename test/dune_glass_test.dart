import 'dart:ui' as ui;

import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/widgets/dune/dune_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  // Bayangan kaca hanya boleh jatuh di luar kotak. BackdropFilter memburamkan
  // apa pun yang sudah tergambar di belakangnya, termasuk bayangan kotaknya
  // sendiri; bayangan yang bocor ke dalam membuat kaca tampak cokelat kotor.
  for (final entry in {
    'DuneGlass': (Widget child) => DuneGlass(child: child),
    'DunePanel': (Widget child) => DunePanel(child: child),
  }.entries) {
    testWidgets('${entry.key} Siang: pusatnya tidak digelapkan bayangan', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: DuneTheme.day,
          home: RepaintBoundary(
            key: const ValueKey('shot'),
            child: Scaffold(
              backgroundColor: const Color(0xFFEAD7B9),
              body: Center(
                child: SizedBox(
                  width: 300,
                  height: 120,
                  child: entry.value(const SizedBox.expand()),
                ),
              ),
            ),
          ),
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')),
      );
      final pixel = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final i = ((150 * image.width) + 200) * 4;
        return [data!.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2)];
      });
      // Pasir #EAD7B9 ditimpa putih .86: pusatnya harus lebih terang dari pasir.
      final luminance =
          (0.2126 * pixel![0] + 0.7152 * pixel[1] + 0.0722 * pixel[2]) / 255;
      expect(luminance, greaterThan(0.85));
    });
  }
}
