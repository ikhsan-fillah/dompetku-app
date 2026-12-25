import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_swipe_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Geser dua tahap (W14 `geser2`): ikut jari, ambang rilis, bisa dibatalkan,
/// dan tidak mengunci setelah batal.
void main() {
  tearDown(Get.reset);

  var deleted = 0;
  var edited = 0;
  var taps = 0;

  Future<void> pump(WidgetTester tester, {int rows = 1}) async {
    deleted = edited = taps = 0;
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(Appearance.duneNight);
    Get.put(service);
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: DuneScope(
          isDay: false,
          child: Scaffold(
            body: ListView(
              children: [
                for (var i = 0; i < rows; i++)
                  DuneSwipeRow(
                    key: ValueKey('swipe-$i'),
                    onDelete: () => deleted++,
                    onEdit: () => edited++,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => taps++,
                      child: SizedBox(
                        key: Key('row-$i'),
                        height: 70,
                        width: double.infinity,
                        child: Text('Baris $i'),
                      ),
                    ),
                  ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double dx(WidgetTester tester, [int i = 0]) =>
      tester.getTopLeft(find.byKey(Key('row-$i'))).dx;

  testWidgets(
    'geser kiri melewati 48: menetap terbuka, ketuk hapus menghapus',
    (tester) async {
      await pump(tester);
      await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
      await tester.pumpAndSettle();
      expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
      expect(deleted, 0);
      await tester.tap(find.byIcon(DuneIcons.hapus));
      await tester.pumpAndSettle();
      expect(deleted, 1);
    },
  );

  testWidgets('geser kiri kurang dari 48: kembali tanpa menghapus', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-30, 0));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(0, 1));
    expect(deleted, 0);
  });

  testWidgets('geser balik: terbuka lalu digeser ke kanan menutup mulus', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const Key('row-0')), const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(0, 1));
    expect(deleted + edited, 0);
    // Baris kembali bisa diketuk.
    await tester.tap(find.byKey(const Key('row-0')));
    expect(taps, 1);
  });

  testWidgets('mengikuti jari 1:1 selagi ditahan', (tester) async {
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    await g.moveBy(const Offset(-30, 0));
    await tester.pump();
    await g.moveBy(const Offset(-20, 0));
    await tester.pump();
    // Kemiringan touch slop (18) dibuang di awal; sisanya ikut jari.
    final shifted = dx(tester);
    expect(shifted, lessThan(-15));
    expect(shifted, greaterThan(-50));
    await g.moveBy(const Offset(10, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveBy(const Offset(10, 0));
    await tester.pump(const Duration(milliseconds: 16));
    expect(dx(tester), greaterThan(shifted));
    await g.up();
    await tester.pumpAndSettle();
  });

  testWidgets('geser bertahap seperti jari sungguhan: terus mengikuti sampai '
      'menetap, lalu hapus lewat tombol', (tester) async {
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    var last = 0.0;
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(-8, 0));
      await tester.pump(const Duration(milliseconds: 16));
      // Setiap langkah menggeser baris lebih jauh: gestur tidak terputus
      // ketika tombol hapus muncul di balik baris.
      if (i > 2) expect(dx(tester), lessThan(last));
      last = dx(tester);
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
    await tester.tap(find.byIcon(DuneIcons.hapus));
    await tester.pumpAndSettle();
    expect(deleted, 1);
  });

  testWidgets('geser kiri melewati 180: langsung hapus', (tester) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-230, 0));
    await tester.pump();
    expect(deleted, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('geser kanan melewati 90: ubah, baris kembali', (tester) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(130, 0));
    await tester.pumpAndSettle();
    expect(edited, 1);
    expect(dx(tester), closeTo(0, 1));
  });

  testWidgets('geser kanan kurang dari 90: tidak mengubah', (tester) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(edited, 0);
    expect(dx(tester), closeTo(0, 1));
  });

  testWidgets('tombol ubah di kiri tidak tertutup lapisan geser', (
    tester,
  ) async {
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    await g.moveBy(const Offset(60, 0));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(edited, 0);
  });

  testWidgets('gestur dibatalkan di tengah geser: baris tidak tersangkut', (
    tester,
  ) async {
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    await g.moveBy(const Offset(-30, 0));
    await tester.pump();
    await g.moveBy(const Offset(-20, 0));
    await tester.pump();
    expect(dx(tester), lessThan(-5));
    await g.cancel();
    await tester.pumpAndSettle();
    final rest = dx(tester);
    expect(
      rest.abs() < 1 || (rest + DuneSwipeRow.reveal).abs() < 1,
      isTrue,
      reason: 'baris harus berhenti di posisi diam, bukan di tengah: $rest',
    );
    expect(deleted + edited, 0);
  });

  testWidgets('gulir tegak menutup baris yang terbuka', (tester) async {
    await pump(tester, rows: 3);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
    await tester.drag(find.byKey(const Key('row-2')), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(0, 1));
  });

  testWidgets('membuka baris lain menutup yang sebelumnya', (tester) async {
    await pump(tester, rows: 2);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const Key('row-1')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    expect(dx(tester, 0), closeTo(0, 1));
    expect(dx(tester, 1), closeTo(-DuneSwipeRow.reveal, 1));
  });

  testWidgets('hapus gagal: baris kembali dan masih bisa digeser lagi', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-230, 0));
    await tester.pump();
    expect(deleted, 1);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(0, 1));
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
  });
}
