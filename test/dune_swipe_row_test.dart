import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_swipe_row.dart';
import 'package:dompetku_app/features/drafts/pages/drafts_page.dart';
import 'package:dompetku_app/features/drafts/pages/dune_drafts_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  var deleteOk = true;

  Future<void> pump(WidgetTester tester, {int rows = 1}) async {
    deleted = edited = taps = 0;
    deleteOk = true;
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
                    onDelete: () async {
                      deleted++;
                      return deleteOk;
                    },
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

  /// Ketuk tombol hapus lalu setujui konfirmasi yang tumbuh darinya.
  Future<void> confirmDelete(WidgetTester tester) async {
    await tester.tap(find.byIcon(DuneIcons.hapus));
    await tester.pumpAndSettle();
    expect(find.text('Batal'), findsOneWidget);
    expect(deleted, 0, reason: 'belum dihapus sebelum dikonfirmasi');
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
  }

  double height(WidgetTester tester, [int i = 0]) => tester
      .getSize(find.byKey(ValueKey('swipe-$i'), skipOffstage: false))
      .height;

  Color buttonColor(WidgetTester tester, IconData icon) {
    final box = tester.widget<Container>(
      find
          .ancestor(of: find.byIcon(icon), matching: find.byType(Container))
          .first,
    );
    return (box.decoration! as BoxDecoration).color!;
  }

  testWidgets(
    'geser kiri melewati 48: menetap terbuka, ketuk hapus menghapus',
    (tester) async {
      await pump(tester);
      await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
      await tester.pumpAndSettle();
      expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
      expect(deleted, 0);
      await confirmDelete(tester);
      expect(deleted, 1);
      expect(height(tester), 0);
    },
  );

  testWidgets('batal di konfirmasi: baris menutup, tidak terhapus', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(DuneIcons.hapus));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(deleted, 0);
    expect(dx(tester), closeTo(0, 1));
    expect(height(tester), 70);
  });

  testWidgets('melewati ambang: warna berubah, ikon melompat, getar sekali', (
    tester,
  ) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add('${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(buttonColor(tester, DuneIcons.hapus), DuneSwipeRow.deleteColor);
    expect(haptics, isEmpty, reason: 'ambang 48 tidak bergetar');
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(dx(tester), lessThan(-DuneSwipeRow.deleteAt));
    expect(buttonColor(tester, DuneIcons.hapus), DuneSwipeRow.deleteArmedColor);
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
    final scale = tester.widget<Transform>(
      find
          .ancestor(
            of: find.byIcon(DuneIcons.hapus),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(scale.transform.getMaxScaleOnAxis(), closeTo(1.28, 0.02));
    // Mundur lagi: warna dan ikon kembali.
    await g.moveBy(const Offset(120, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(buttonColor(tester, DuneIcons.hapus), DuneSwipeRow.deleteColor);
    await g.up();
    await tester.pumpAndSettle();
    expect(deleted, 0);
  });

  testWidgets('geser kanan jauh: karet, tidak lewat 190', (tester) async {
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    for (var i = 0; i < 12; i++) {
      await g.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(dx(tester), greaterThan(150));
    expect(dx(tester), lessThan(DuneSwipeRow.resistAt + DuneSwipeRow.rubber));
    expect(buttonColor(tester, DuneIcons.ubah), DuneSwipeRow.editArmedColor);
    await g.up();
    await tester.pumpAndSettle();
    expect(edited, 1);
  });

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
    await confirmDelete(tester);
    expect(deleted, 1);
  });

  testWidgets('geser kiri melewati 180: langsung hapus', (tester) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-230, 0));
    await tester.pumpAndSettle();
    expect(deleted, 1);
    expect(height(tester), 0);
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

  testWidgets('dibatalkan sistem sesudah lewat ambang: tidak menghapus', (
    tester,
  ) async {
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(-40, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(dx(tester), lessThan(-DuneSwipeRow.deleteAt));
    await g.cancel();
    await tester.pumpAndSettle();
    expect(deleted, 0);
    expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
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
    deleteOk = false;
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-230, 0));
    await tester.pumpAndSettle();
    expect(deleted, 1);
    expect(dx(tester), closeTo(0, 1));
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
  });

  testWidgets('hapus berhasil: baris tidak muncul lagi walau daftar lambat', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-230, 0));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(deleted, 1);
    expect(height(tester), 0);
  });

  testWidgets('lemparan cepat lewat 60 menghapus; pelan tidak', (tester) async {
    await pump(tester);
    await tester.timedDrag(
      find.byKey(const Key('row-0')),
      const Offset(-110, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(deleted, 0);
    expect(dx(tester), closeTo(-DuneSwipeRow.reveal, 1));
    await tester.drag(find.byKey(const Key('row-0')), const Offset(120, 0));
    await tester.pumpAndSettle();
    await tester.fling(
      find.byKey(const Key('row-0')),
      const Offset(-110, 0),
      2000,
    );
    await tester.pumpAndSettle();
    expect(deleted, 1);
  });

  testWidgets('tombol hapus melebar mengikuti jari dan pudar masuk', (
    tester,
  ) async {
    await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    await g.moveBy(const Offset(-30, 0));
    await tester.pump();
    Finder button() => find.ancestor(
      of: find.byIcon(DuneIcons.hapus),
      matching: find.byType(Container),
    );
    for (final step in [-20.0, -40.0]) {
      await g.moveBy(Offset(step, 0));
      await tester.pump();
      expect(
        tester.getSize(button().first).width,
        closeTo(-dx(tester) - DuneSwipeRow.buttonGap, 0.5),
      );
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(
      tester.getSize(button().first).width,
      closeTo(DuneSwipeRow.reveal - DuneSwipeRow.buttonGap, 1),
    );
  });

  testWidgets('ketukan selagi pegas menuju terbuka tidak membuka rincian', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    // Pegas masih berjalan.
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tapAt(tester.getCenter(find.byKey(const Key('row-0'))));
    await tester.pumpAndSettle();
    expect(taps, 0);
    expect(dx(tester), closeTo(0, 1));
  });

  testWidgets('menyentuh baris yang bergerak menghentikan pegas', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(130, 0));
    await tester.pump(const Duration(milliseconds: 16));
    final g = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('row-0'))),
    );
    await tester.pump();
    final held = dx(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(dx(tester), held);
    await g.up();
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(0, 1));
  });

  testWidgets('ketuk area lain menutup baris yang terbuka', (tester) async {
    await pump(tester);
    await tester.drag(find.byKey(const Key('row-0')), const Offset(-70, 0));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 600));
    await tester.pumpAndSettle();
    expect(dx(tester), closeTo(0, 1));
    expect(deleted, 0);
  });

  testWidgets('tanpa hapus: geser kiri diam, geser kanan tetap mengubah', (
    tester,
  ) async {
    var edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: DuneScope(
          isDay: false,
          child: Scaffold(
            body: ListView(
              children: [
                DuneSwipeRow(
                  height: null,
                  onEdit: () => edits++,
                  child: const SizedBox(height: 90, child: Text('penampung')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final row = find.text('penampung');
    await tester.drag(row, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(row).dx, closeTo(0, 1));
    expect(find.byIcon(DuneIcons.hapus), findsNothing);
    await tester.drag(row, const Offset(130, 0));
    await tester.pumpAndSettle();
    expect(edits, 1);
    expect(tester.getSize(find.byType(DuneSwipeRow)).height, 90);
  });

  testWidgets('hapus yang tidak bisa diurungkan bertanya dulu, juga saat '
      'digeser penuh', (tester) async {
    var answer = false;
    var asked = 0;
    var removed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: DuneScope(
          isDay: false,
          child: Scaffold(
            body: ListView(
              children: [
                DuneSwipeRow(
                  height: null,
                  confirmDelete: () async {
                    asked++;
                    return answer;
                  },
                  onDelete: () async {
                    removed++;
                    return true;
                  },
                  child: const SizedBox(height: 70, child: Text('kategori')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final row = find.text('kategori');
    await tester.drag(row, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect((asked, removed), (1, 0));
    expect(tester.getTopLeft(row).dx, closeTo(0, 1));

    answer = true;
    await tester.drag(row, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect((asked, removed), (2, 1));
  });

  test('kartu Draf memakai jarak yang sama, arti kiri/kanan tetap', () {
    expect(duneDraftSwipeDecision(95, 0), DraftSwipe.confirm);
    expect(duneDraftSwipeDecision(80, 0), DraftSwipe.none);
    expect(duneDraftSwipeDecision(70, 1500), DraftSwipe.confirm);
    expect(duneDraftSwipeDecision(-120, 0), DraftSwipe.none);
    expect(duneDraftSwipeDecision(-190, 0), DraftSwipe.dismiss);
    expect(duneDraftSwipeDecision(-70, -1500), DraftSwipe.dismiss);
    // Lemparan berlawanan arah tidak menentukan.
    expect(duneDraftSwipeDecision(-70, 1500), DraftSwipe.none);
  });
}
