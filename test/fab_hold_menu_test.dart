import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/widgets/app_bottom_nav.dart';
import 'package:dompetku_app/core/widgets/fab_hold_hint.dart';
import 'package:dompetku_app/core/widgets/fab_hold_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  group('fabMenuRects dan fabMenuHitIndex', () {
    final rects = fabMenuRects(fabTopCenter: const Offset(200, 700), count: 2);

    test('item terakhir paling dekat FAB, pertama paling atas', () {
      expect(rects[1].bottom, lessThan(700));
      expect(rects[0].bottom, lessThan(rects[1].top));
      expect(rects[0].center.dx, 200);
    });

    test('titik di dalam item mengembalikan indeksnya', () {
      expect(fabMenuHitIndex(rects[0].center, rects), 0);
      expect(fabMenuHitIndex(rects[1].center, rects), 1);
    });

    test('titik jauh dari semua item mengembalikan null', () {
      expect(fabMenuHitIndex(const Offset(10, 10), rects), isNull);
      expect(fabMenuHitIndex(const Offset(200, 720), rects), isNull);
    });

    test('toleransi tepi (slop) menangkap jari yang meleset sedikit', () {
      final p = Offset(rects[0].left - 5, rects[0].center.dy);
      expect(fabMenuHitIndex(p, rects), 0);
      expect(fabMenuHitIndex(p, rects, slop: 0), isNull);
    });
  });

  group('tahan FAB', () {
    late List<String> log;

    Future<void> pumpNav(WidgetTester tester) async {
      log = [];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: AppBottomNav(
                currentIndex: 0,
                onSelect: (_) {},
                onAdd: () => log.add('tap'),
                fabMenu: [
                  FabMenuItem(
                    label: 'Foto Struk',
                    icon: LucideIcons.scanLine,
                    onSelected: () => log.add('foto'),
                  ),
                  FabMenuItem(
                    label: 'Input Manual',
                    icon: LucideIcons.pencil,
                    onSelected: () => log.add('manual'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('ketuk singkat tetap memanggil onAdd, tanpa menu', (
      tester,
    ) async {
      await pumpNav(tester);
      await tester.tap(find.byIcon(LucideIcons.plus));
      await tester.pump(const Duration(milliseconds: 400));
      expect(log, ['tap']);
      expect(find.text('Foto Struk'), findsNothing);
    });

    testWidgets('tahan lalu geser ke item dan lepas menjalankan item itu', (
      tester,
    ) async {
      await pumpNav(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(LucideIcons.plus)),
      );
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('Foto Struk'), findsOneWidget);
      expect(find.text('Input Manual'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await gesture.moveTo(tester.getCenter(find.text('Foto Struk')));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(log, ['foto']);
      expect(find.text('Foto Struk'), findsNothing);
    });

    testWidgets('lepas di luar menu menutup tanpa aksi apa pun', (
      tester,
    ) async {
      await pumpNav(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(LucideIcons.plus)),
      );
      await tester.pump(const Duration(milliseconds: 220));
      await gesture.moveTo(const Offset(5, 5));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      expect(find.text('Foto Struk'), findsNothing);
    });

    testWidgets(
      'tahan lalu lepas tanpa bergeser tidak dihitung sebagai ketuk',
      (tester) async {
        await pumpNav(tester);
        final gesture = await tester.startGesture(
          tester.getCenter(find.byIcon(LucideIcons.plus)),
        );
        await tester.pump(const Duration(milliseconds: 220));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(log, isEmpty);
      },
    );

    testWidgets('aksi semantik membuka item tanpa gestur tahan', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpNav(tester);
      final node = tester.getSemantics(
        find.bySemanticsLabel('Tambah transaksi'),
      );
      expect(node.getSemanticsData().customSemanticsActionIds, isNotNull);
      expect(node.getSemanticsData().customSemanticsActionIds!.length, 2);
      handle.dispose();
    });
  });

  group('FabHoldHint', () {
    Future<void> pumpHint(
      WidgetTester tester, {
      required bool seen,
      required void Function() onMark,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: FabHoldHint(
                delay: const Duration(milliseconds: 100),
                wasSeen: () async => seen,
                markSeen: () async => onMark(),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('sudah pernah dilihat: tidak tampil', (tester) async {
      var marked = false;
      await pumpHint(tester, seen: true, onMark: () => marked = true);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tahan lalu geser ke atas'), findsNothing);
      expect(marked, isFalse);
    });

    testWidgets(
      'pertama kali: tampil setelah jeda dan menandai sudah dilihat',
      (tester) async {
        var marked = false;
        await pumpHint(tester, seen: false, onMark: () => marked = true);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Tahan lalu geser ke atas'), findsOneWidget);
        expect(marked, isTrue);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('sentuhan apa pun menyembunyikan petunjuk', (tester) async {
      await pumpHint(tester, seen: false, onMark: () {});
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Tahan lalu geser ke atas'), findsOneWidget);
      final g = await tester.startGesture(const Offset(20, 20));
      await tester.pump();
      await g.up();
      await tester.pump();
      expect(find.text('Tahan lalu geser ke atas'), findsNothing);
    });
  });
}
