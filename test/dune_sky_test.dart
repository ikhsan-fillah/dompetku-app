import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('langit menurut jam', () {
    DuneSkyTone at(int hour, [int minute = 0]) =>
        DuneSkyTone.at(DateTime(2026, 12, 24, hour, minute));

    test('fajar, siang, senja, lalu malam menurut jam lokal', () {
      expect(at(3, 59), DuneSkyTone.malam);
      expect(at(4), DuneSkyTone.fajar);
      expect(at(5, 59), DuneSkyTone.fajar);
      expect(at(6), DuneSkyTone.siang);
      expect(at(15, 59), DuneSkyTone.siang);
      expect(at(16), DuneSkyTone.senja);
      expect(at(18, 29), DuneSkyTone.senja);
      expect(at(18, 30), DuneSkyTone.malam);
      expect(at(23, 59), DuneSkyTone.malam);
      expect(at(0), DuneSkyTone.malam);
    });

    test('senja memakai gambar dasar tanpa lapisan', () {
      expect(DuneSkyTone.senja.hasLayer, isFalse);
      for (final tone in DuneSkyTone.values.where(
        (t) => t != DuneSkyTone.senja,
      )) {
        expect(tone.hasLayer, isTrue, reason: '$tone');
      }
    });

    for (final isDay in [false, true]) {
      for (final tone in DuneSkyTone.values) {
        testWidgets('$tone tergambar di ${isDay ? 'Siang' : 'Malam'}', (
          tester,
        ) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: isDay ? DuneTheme.day : DuneTheme.night,
              home: SizedBox(
                width: 300,
                height: 400,
                child: DuneSky(
                  isDay: isDay,
                  now: () => DateTime(2026, 12, 24, switch (tone) {
                    DuneSkyTone.fajar => 5,
                    DuneSkyTone.siang => 12,
                    DuneSkyTone.senja => 17,
                    DuneSkyTone.malam => 22,
                  }),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 1));
          expect(find.byKey(Key('dune-sky-${tone.name}')), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('langit berganti saat jam berganti tanpa membuka ulang', (
      tester,
    ) async {
      var hour = 12;
      await tester.pumpWidget(
        MaterialApp(
          theme: DuneTheme.night,
          home: DuneSky(
            isDay: false,
            now: () => DateTime(2026, 12, 24, hour),
            refresh: const Duration(minutes: 5),
          ),
        ),
      );
      expect(find.byKey(const Key('dune-sky-siang')), findsOneWidget);
      hour = 22;
      await tester.pump(const Duration(minutes: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('dune-sky-malam')), findsOneWidget);
    });
  });
}
