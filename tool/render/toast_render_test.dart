import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'transaksi_harness.dart';

void main() {
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    final s = RenderKit.suffix(appearance);
    testWidgets('render Pulau $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      await kit.show(
        DuneScope(
          isDay: appearance == Appearance.duneDay,
          child: const Scaffold(body: SizedBox.expand()),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      AppToast.show(
        context: context,
        title: 'Catatan dihapus',
        message: 'Makan siang  Rp 38.000',
        kind: ToastKind.undo,
        actionLabel: 'Urungkan',
        onAction: () {},
      );
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await kit.shot('W13-$s');
      AppToast.hide();
      await tester.pump();
    });
  }
}
