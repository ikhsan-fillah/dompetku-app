import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:dompetku_app/features/shell/pages/main_shell_page.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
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
  }
}
