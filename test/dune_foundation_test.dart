import 'dart:io';

import 'package:dompetku_app/core/theme/dune/dune_assets.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/widgets/dune/dune_button.dart';
import 'package:dompetku_app/core/widgets/dune/dune_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  test('semua gambar Dune yang tidak pribadi ada di repo', () {
    final paths = [
      for (final art in DuneArt.values.where((art) => !art.private)) ...[
        art.resolve(isDay: false),
        art.resolve(isDay: true),
      ],
      for (var i = 0; i <= 20; i++) ...[
        DuneArt.hourglass(i / 20),
        DuneArt.vessel(i / 20),
      ],
    ];
    final missing = paths.where((path) => !File(path).existsSync());
    expect(missing, isEmpty);
  });

  test('bingkai jam dan bejana dibulatkan ke 5 persen dan dibatasi', () {
    expect(DuneArt.hourglass(0.62), endsWith('jam-060.webp'));
    expect(DuneArt.hourglass(-0.4), endsWith('jam-000.webp'));
    expect(DuneArt.vessel(1.7), endsWith('air-100.webp'));
  });

  for (final (name, tokens) in [
    ('Malam', DuneTokens.night),
    ('Siang', DuneTokens.day),
  ]) {
    test('teks $name terbaca di latarnya (minimal 4,5:1)', () {
      for (final color in [
        tokens.text,
        tokens.textSoft,
        tokens.textMuted,
        tokens.accent,
        tokens.earn,
        tokens.danger,
      ]) {
        expect(
          _contrast(color, tokens.background),
          greaterThanOrEqualTo(4.5),
          reason: '$color',
        );
      }
    });
  }

  testWidgets('kartu, kaca, dan tombol Dune memakai token halamannya', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: DuneScope(
          isDay: true,
          child: Scaffold(
            body: Column(
              children: [
                const DunePanel(child: Text('kartu')),
                const DuneGlass(child: Text('kaca')),
                DuneButton(label: 'Simpan', onPressed: () => taps++),
                const DuneButton(label: 'Mati', onPressed: null),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Simpan'));
    await tester.tap(find.text('Mati'));
    expect(taps, 1);
    expect(
      DuneTokens.of(tester.element(find.text('kartu'))),
      same(DuneTokens.day),
    );
    expect(tester.getSize(find.byType(DuneButton).first).height, 52);
  });
}
