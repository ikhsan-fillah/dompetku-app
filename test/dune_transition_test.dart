import 'package:dompetku_app/app/routes/app_pages.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/widgets/dune/dune_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(Get.reset);

  test(
    'semua halaman memakai transisi kedalaman (klasik ikut tema Material)',
    () {
      for (final page in AppPages.pages) {
        expect(
          page.customTransition,
          isA<DuneDepthTransition>(),
          reason: page.name,
        );
      }
    },
  );

  testWidgets('durasi transisi mengikuti tampilan yang dipilih', (
    tester,
  ) async {
    final service = Get.put(AppearanceService(SharedPrefsService()));
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    await service.select(Appearance.duneNight);
    expect(Get.defaultTransitionDuration, DuneDepthTransition.duration);
    await service.select(Appearance.classic);
    expect(Get.defaultTransitionDuration, const Duration(milliseconds: 300));
    await service.select(Appearance.duneDay);
    expect(Get.defaultTransitionDuration, DuneDepthTransition.duration);
  });

  testWidgets('halaman baru tampak sejak awal, halaman lama tetap pekat', (
    tester,
  ) async {
    final service = Get.put(AppearanceService(SharedPrefsService()));
    await tester.pumpWidget(
      GetMaterialApp(home: const Scaffold(body: Text('lama'))),
    );
    await service.select(Appearance.duneNight);
    expect(DuneDepthTransition.duration, const Duration(milliseconds: 320));

    double opacityOf(String text) => tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text(text), matching: find.byType(Opacity)),
        )
        .fold(1.0, (value, widget) => value * widget.opacity);

    Get.key.currentState!.push(
      duneRoute<void>(() => const Scaffold(body: Text('baru'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(opacityOf('baru'), greaterThan(0.3));
    expect(opacityOf('lama'), 1);
    // Pudar selesai di 35% perjalanan.
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacityOf('baru'), 1);
    expect(opacityOf('lama'), 1);
    await tester.pumpAndSettle();

    // Keluar: halaman atas hilang dalam 240 ms, halaman bawah pekat sejak awal.
    Get.key.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(opacityOf('lama'), 1);
    expect(opacityOf('baru'), lessThan(1));
    await tester.pump(const Duration(milliseconds: 210));
    expect(opacityOf('baru'), 0);
    await tester.pumpAndSettle();
    expect(find.text('baru'), findsNothing);
  });
}
