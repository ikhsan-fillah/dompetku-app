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
}
