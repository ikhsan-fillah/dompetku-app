import 'package:dompetku_app/features/home/widgets/home_shortcuts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  for (final scale in [1.0, 1.3]) {
    testWidgets(
      'pintasan klasik memuat Kalender tanpa overflow, teks ${(scale * 100).round()}%',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const Scaffold(body: HomeShortcuts()),
          ),
        );
        for (final label in [
          'Laporan',
          'Tabungan',
          'Berulang',
          'Rekap',
          'Kalender',
        ]) {
          expect(find.text(label), findsOneWidget);
        }
        // Satu baris di 100%, dua baris saat teks diperbesar.
        final top = tester.getTopLeft(find.text('Kalender')).dy;
        final first = tester.getTopLeft(find.text('Laporan')).dy;
        expect(top == first, scale == 1.0);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
