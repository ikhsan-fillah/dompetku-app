import 'package:dompetku_app/core/i18n/app_translations.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/features/profile/pages/theme_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppearanceService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = Get.put(AppearanceService(SharedPrefsService()));
  });
  tearDown(Get.reset);

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('id', 'ID'),
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: const ThemePage(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('klasik terpilih di awal dan memakai tampilan klasik', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(find.byType(DunePage), findsNothing);
    expect(
      tester.getSemantics(find.text('Tally klasik')),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
    semantics.dispose();
    await tester.pumpAndSettle();
  });

  testWidgets('memilih Dune mengganti halaman, lalu bisa kembali ke klasik', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Dune Malam'));
    await tester.pumpAndSettle();
    expect(service.current, Appearance.duneNight);
    expect(find.byType(DunePage), findsOneWidget);

    await tester.tap(find.text('Dune Siang'));
    await tester.pumpAndSettle();
    expect(service.current, Appearance.duneDay);

    await tester.tap(find.text('Tally klasik'));
    await tester.pumpAndSettle();
    expect(service.current, Appearance.classic);
    expect(find.byType(DunePage), findsNothing);
    expect(await SharedPrefsService().getAppearance(), 'klasik');
  });

  testWidgets('sakelar langit dua kali cepat berakhir di pilihan terakhir', (
    tester,
  ) async {
    await service.select(Appearance.duneNight);
    await open(tester);
    final skySwitch = find.byKey(const ValueKey('dune-sky-switch'));
    await tester.tap(skySwitch);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(skySwitch);
    await tester.pump(const Duration(milliseconds: 40));
    // Tangkapan gambar lama dari ketukan pertama selesai belakangan.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(service.current, Appearance.duneNight);
    expect(tester.takeException(), isNull);
  });

  for (final appearance in Appearance.values) {
    testWidgets('tidak meluap pada teks 200% (${appearance.label})', (
      tester,
    ) async {
      await service.select(appearance);
      await open(tester, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('keyboard terbuka tidak menggeser atau memampatkan latar Dune', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Future<Size> backdrop(double keyboard) async {
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('id', 'ID'),
          theme: AppTheme.light,
          home: const DuneScope(
            isDay: false,
            child: DunePage(title: 'Uji', child: SizedBox()),
          ),
        ),
      );
      await tester.pump();
      return tester.getSize(find.byType(DuneBackdrop));
    }

    final closed = await backdrop(0);
    final open = await backdrop(300);
    expect(open, closed);
    tester.view.resetViewInsets();
  });
}
