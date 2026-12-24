import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:dompetku_app/features/shell/pages/main_shell_page.dart';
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
    });
  }
}
