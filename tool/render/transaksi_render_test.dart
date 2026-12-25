import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:dompetku_app/features/shell/pages/main_shell_page.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/widgets/dune/dune_swipe_row.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'transaksi_harness.dart';

void main() {
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render Transaksi ${appearance.name}', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      Get.find<MainShellController>().select(1);
      await kit.show(const MainShellPage());
      await kit.shot('L12-${RenderKit.suffix(appearance)}');
      // Digulir 170 piksel: judul besar menyusut, ikon cari muncul di atas.
      await tester.drag(find.byType(ListView).first, const Offset(0, -170));
      await tester.pumpAndSettle();
      await kit.shot('L12g-${RenderKit.suffix(appearance)}');
    });
    testWidgets('render Kosong transaksi ${appearance.name}', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance, data: const []);
      Get.find<MainShellController>().select(1);
      await kit.show(const MainShellPage());
      await kit.shot('L60-${RenderKit.suffix(appearance)}');
    });
    testWidgets('render Kosong cari ${appearance.name}', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      final c = await kit.setUp(appearance);
      Get.find<MainShellController>().select(1);
      await kit.show(const MainShellPage());
      await tester.enterText(find.byType(TextField).first, 'xyz');
      c.state.value = const ResourceState.empty();
      await tester.pump(const Duration(milliseconds: 900));
      await kit.shot('L61-${RenderKit.suffix(appearance)}');
    });
    testWidgets('render cari, geser, periode ${appearance.name}', (
      tester,
    ) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      final c = await kit.setUp(appearance);
      await c.setPreset(DateRangePreset.currentMonth);
      Get.find<MainShellController>().select(1);
      await kit.show(const MainShellPage());
      final m = RenderKit.suffix(appearance);
      // Lembar Pilih periode dari Transaksi.
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.hint == 'Pilih periode',
        ),
      );
      await tester.pumpAndSettle();
      await kit.shot('L25t-$m');
      await tester.tap(find.byIcon(DuneIcons.tutup).last);
      await tester.pumpAndSettle();
      // Dua baris digeser dan ditahan: hapus dan ubah lewat ambang.
      final left = await tester.startGesture(
        tester.getCenter(find.byType(DuneSwipeRow).at(0)),
        pointer: 1,
      );
      for (var i = 0; i < 6; i++) {
        await left.moveBy(const Offset(-38, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final right = await tester.startGesture(
        tester.getCenter(find.byType(DuneSwipeRow).at(1)),
        pointer: 2,
      );
      for (var i = 0; i < 6; i++) {
        await right.moveBy(const Offset(24, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await kit.shot('L12s-$m');
      await left.cancel();
      await right.cancel();
      // Tutup baris yang tertinggal terbuka.
      await tester.tapAt(const Offset(250, 66));
      await tester.pumpAndSettle();
      // Kolom cari melayang terbuka di atas judul.
      await tester.drag(find.byType(ListView).first, const Offset(0, -170));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(DuneIcons.cari).last);
      await tester.pumpAndSettle();
      await kit.shot('L12c-$m');
    });
  }
}
