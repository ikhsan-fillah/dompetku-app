import 'package:dompetku_app/core/theme/dune/dune_assets.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/core/widgets/dune/dune_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  DuneScene scene, {
  required bool isDay,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: Size(width, 844), disableAnimations: true),
      child: DuneScope(
        isDay: isDay,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DuneBackdrop(scene: scene),
        ),
      ),
    ),
  );
}

Finder _asset(String name) => find.byWidgetPredicate(
  (w) => w is Image && w.image is ResizeImage
      ? ((w.image as ResizeImage).imageProvider as AssetImage).assetName
            .endsWith(name)
      : w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.endsWith(name),
);

void main() {
  testWidgets('gambar diletakkan menurut x, y, lebar rancangan 390', (
    tester,
  ) async {
    await _pump(tester, DuneScene.transaksi, isDay: false);
    final image = _asset('gurun-senja.webp');
    expect(image, findsOneWidget);
    final rect = tester.getRect(image);
    expect(rect.left, 0);
    expect(rect.top, -150);
    expect(rect.width, 390);
  });

  testWidgets('di layar lebih lebar letak ikut berskala', (tester) async {
    await _pump(tester, DuneScene.latar(), isDay: false, width: 780);
    final rect = tester.getRect(_asset('gurun-senja-buram.webp'));
    expect(rect.left, -130);
    expect(rect.top, -500);
    expect(rect.width, 1040);
  });

  testWidgets('Siang memakai berkas Siang', (tester) async {
    await _pump(tester, DuneScene.transaksi, isDay: true);
    expect(_asset('gurun-siang.webp'), findsOneWidget);
    expect(_asset('gurun-senja.webp'), findsNothing);
  });

  testWidgets('setiap bagian bayangan berujung di warna latar', (tester) async {
    for (final isDay in [false, true]) {
      await _pump(tester, DuneScene.transaksi, isDay: isDay);
      final box = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('dune-scrim')),
      );
      final gradient =
          (box.decoration as BoxDecoration).gradient! as LinearGradient;
      final bg = isDay
          ? DuneTokens.day.background
          : DuneTokens.night.background;
      expect(gradient.colors.last, bg);
    }
  });

  test('semua pratel punya gambar yang ada di DuneArt', () {
    for (final scene in DuneScene.all) {
      expect(DuneArt.values, contains(scene.art));
      expect(scene.stops.length, scene.alphas.length);
    }
  });
}
