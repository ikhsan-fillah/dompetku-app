import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/medals/data/medal_repository.dart';
import 'package:dompetku_app/features/medals/models/medal.dart';
import 'package:dompetku_app/features/medals/pages/medals_page.dart';
import 'package:dompetku_app/features/medals/widgets/dune_medal_celebration.dart';
import 'package:dompetku_app/features/recap/pages/monthly_recap_page.dart';
import 'package:dompetku_app/features/recap/pages/recaps_page.dart';
import 'package:dompetku_app/features/recap/pages/yearly_recap_page.dart';
import 'rekap_fixture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Medals implements MedalRepository {
  @override
  Future<List<EarnedMedal>> getAll() async => [
    EarnedMedal(key: MedalKey.mawCacing, earnedAt: DateTime(2026, 11, 2)),
    EarnedMedal(key: MedalKey.tetesAir, earnedAt: DateTime(2026, 11, 5)),
    EarnedMedal(key: MedalKey.cincinAir, earnedAt: DateTime(2026, 11, 8)),
    EarnedMedal(key: MedalKey.pintuSietch, earnedAt: DateTime(2026, 11, 12)),
    EarnedMedal(key: MedalKey.thumper, earnedAt: DateTime(2026, 11, 20)),
    EarnedMedal(key: MedalKey.bulanKembar, earnedAt: DateTime(2026, 11, 25)),
    EarnedMedal(key: MedalKey.tikusGurun, earnedAt: DateTime(2026, 12, 1)),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> loadFonts() async {
    for (final f in {
      'DuneManrope': [
        'assets/fonts/dune_manrope_500.ttf',
        'assets/fonts/dune_manrope_600.ttf',
        'assets/fonts/dune_manrope_700.ttf',
        'assets/fonts/dune_manrope_800.ttf',
      ],
      'DuneDisplay': ['assets/fonts/dune_display.ttf'],
      'DuneIkon': ['assets/fonts/DuneIkon.ttf'],
      'DuneSerif': ['assets/fonts/dune_serif_italic.ttf'],
    }.entries) {
      final loader = FontLoader(f.key);
      for (final path in f.value) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  }

  Future<void> setUpApp(Appearance appearance) async {
    SharedPreferences.setMockInitialValues({'displayName': 'Ikzy'});
    final prefs = SharedPrefsService();
    await Get.put(AppearanceService(prefs)).select(appearance);
    Get.put<MedalRepository>(_Medals());
    RekapFixture().install();
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final dir = Directory(Platform.environment['RENDER_OUT'] ?? '/tmp/render')
      ..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!);
  }

  /// Satu halaman dengan status bar 44 px seperti bingkai prototipe.
  Future<void> show(
    WidgetTester tester,
    Widget page,
    String name,
    Appearance appearance, {
    Future<void> Function()? beforeShot,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            padding: const EdgeInsets.only(top: 44),
            viewPadding: const EdgeInsets.only(top: 44),
          ),
          child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
        ),
        home: page,
      ),
    );
    await beforeShot?.call();
    await shot(
      tester,
      '$name-${appearance == Appearance.duneDay ? 'siang' : 'malam'}',
    );
  }

  final both = [Appearance.duneNight, Appearance.duneDay];

  for (final a in both) {
    testWidgets('render Daftar rekap ${a.name}', (tester) async {
      await loadFonts();
      await setUpApp(a);
      await show(tester, const RecapsPage(), 'L29', a);
    });
    testWidgets('render Rekap bulanan ${a.name}', (tester) async {
      await loadFonts();
      await setUpApp(a);
      for (var i = 0; i < 10; i++) {
        await show(
          tester,
          MonthlyRecapPage(year: 2026, month: 11, initialCard: i),
          'L${30 + i}',
          a,
        );
      }
    });
    testWidgets('render Rekap tahunan ${a.name}', (tester) async {
      await loadFonts();
      await setUpApp(a);
      for (var i = 0; i < 8; i++) {
        await show(
          tester,
          YearlyRecapPage(year: 2026, initialCard: i),
          'L${40 + i}',
          a,
        );
      }
    });
    testWidgets('render Perayaan medali ${a.name}', (tester) async {
      await loadFonts();
      await setUpApp(a);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: 44),
              viewPadding: const EdgeInsets.only(top: 44),
            ),
            child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
          ),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      await tester.pump();
      DuneMedalCelebration.show([MedalKey.tikusGurun, MedalKey.tetesAir]);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump(const Duration(milliseconds: 900));
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')),
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      });
      final dir = Directory(Platform.environment['RENDER_OUT'] ?? '/tmp/render')
        ..createSync(recursive: true);
      File('${dir.path}/W19-${a == Appearance.duneDay ? 'siang' : 'malam'}.png')
          .writeAsBytesSync(bytes!);
      await tester.tapAt(const Offset(195, 400));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));
    });
    testWidgets('render Medali ${a.name}', (tester) async {
      await loadFonts();
      await setUpApp(a);
      await show(tester, const MedalsPage(), 'L28', a);
    });
  }
}
