import 'dart:io';
import 'dart:ui' as ui;

import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Perkakas bersama tes render kelompok profil: memuat huruf, memasang tema,
/// menampilkan halaman 390 x 844 dan menyimpan PNG 2x.
Future<void> loadDuneFonts() async {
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

Future<SharedPrefsService> setUpPrefs(
  Appearance appearance, [
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues({'displayName': 'Ikzy', ...values});
  final prefs = SharedPrefsService();
  await Get.put(AppearanceService(prefs)).select(appearance);
  return prefs;
}

String sideName(Appearance a) => a == Appearance.duneDay ? 'siang' : 'malam';

Future<void> showPage(
  WidgetTester tester,
  Widget page, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool disableAnimations = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          // Bilah status 44 px seperti bingkai acuan.
          padding: const EdgeInsets.only(top: 44),
          viewPadding: const EdgeInsets.only(top: 44),
          disableAnimations: disableAnimations,
          textScaler: TextScaler.linear(textScale),
        ),
        child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
      ),
      home: page,
    ),
  );
}

Future<void> shot(WidgetTester tester, String name) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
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
