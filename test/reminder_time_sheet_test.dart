import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/profile/controllers/profile_controller.dart';
import 'package:dompetku_app/features/profile/pages/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(Get.reset);

  Future<ProfileController> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = Get.put(ProfileController(SharedPrefsService()));
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('21.00').first);
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('tiga pilihan cepat lalu Simpan', (tester) async {
    final controller = await open(tester);

    expect(find.text('19.00'), findsOneWidget);
    expect(find.text('20.00'), findsOneWidget);
    await tester.tap(find.text('19.00'));
    await tester.pump();
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(controller.dailyReminderMinutes.value, 19 * 60);
  });

  testWidgets('jam bebas diisi manual; jam tidak valid menonaktifkan Simpan', (
    tester,
  ) async {
    final controller = await open(tester);

    await tester.enterText(find.byKey(const Key('reminder-hour')), '25');
    await tester.pump();
    expect(find.text('Jam 00-23, menit 00-59.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reminder-hour')), '18');
    await tester.enterText(find.byKey(const Key('reminder-minute')), '45');
    await tester.pump();
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(controller.dailyReminderMinutes.value, 18 * 60 + 45);
  });
}
