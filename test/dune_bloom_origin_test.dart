import 'dart:async';

import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/widgets/dune/dune_bloom_origin.dart';
import 'package:dompetku_app/core/widgets/dune/dune_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DuneBloomOrigin.reset();
  });
  tearDown(Get.reset);

  group('asal mekar', () {
    final route = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    final other = MaterialPageRoute<void>(builder: (_) => const SizedBox());

    test('tanpa tanda tidak ada asal', () {
      expect(DuneBloomOrigin.claim(route), isNull);
    });

    testWidgets('tanda diambil sekali lalu diingat oleh rute itu', (
      tester,
    ) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(key: key, width: 60, height: 60),
          ),
        ),
      );
      expect(DuneBloomOrigin.mark(key.currentContext!), isTrue);
      final rect = DuneBloomOrigin.claim(route);
      expect(rect, const Rect.fromLTWH(0, 0, 60, 60));
      expect(DuneBloomOrigin.claim(route), rect, reason: 'untuk gerak mundur');
      expect(DuneBloomOrigin.claim(other), isNull, reason: 'sekali pakai');
    });

    testWidgets('tanda basi diabaikan', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(home: SizedBox(key: key, width: 10, height: 10)),
      );
      final t0 = DateTime(2026, 12, 24, 10);
      DuneBloomOrigin.mark(key.currentContext!, now: t0);
      expect(
        DuneBloomOrigin.claim(
          other,
          now: t0.add(DuneBloomOrigin.staleAfter * 2),
        ),
        isNull,
      );
    });
  });

  testWidgets('halaman mulai dari kotak yang diketuk dan penuh di akhir', (
    tester,
  ) async {
    final service = Get.put(AppearanceService(SharedPrefsService()));
    await service.select(Appearance.duneNight);
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(
      GetMaterialApp(
        home: Align(
          alignment: const Alignment(-0.5, -0.5),
          child: SizedBox(key: key, width: 80, height: 80),
        ),
        getPages: [
          GetPage(
            name: '/tujuan',
            customTransition: DuneDepthTransition(),
            page: () => const ColoredBox(
              key: ValueKey('tujuan'),
              color: Colors.teal,
              child: SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
    await tester.pump();
    final origin = tester.getRect(find.byKey(key));
    DuneBloomOrigin.mark(key.currentContext!);
    unawaited(Get.toNamed<void>('/tujuan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final clip = find.ancestor(
      of: find.byKey(const ValueKey('tujuan')),
      matching: find.byType(ClipRRect),
    );
    final early = tester.getRect(clip.first);
    expect(early.width, lessThan(200), reason: 'masih kecil di awal');
    expect(early.center.dx, closeTo(origin.center.dx, 60));
    await tester.pumpAndSettle();
    expect(tester.getRect(clip.first).size, const Size(400, 800));
  });
}
