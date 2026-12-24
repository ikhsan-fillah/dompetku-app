import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/features/receipt/services/receipt_sight.dart';
import 'package:dompetku_app/features/receipt/views/dune_scan_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fake_scan_camera.dart';
import 'transaksi_harness.dart';

/// Struk contoh yang "terlihat kamera": kertas krem miring di atas latar.
class _SampleReceipt extends StatelessWidget {
  const _SampleReceipt();

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF2B2520);
    const soft = Color(0xFF5A5048);
    TextStyle t(double size, FontWeight w, [Color c = ink]) => TextStyle(
      fontFamily: DuneTheme.fontFamily,
      fontSize: size,
      fontWeight: w,
      color: c,
      height: 1.5,
      decoration: TextDecoration.none,
    );
    Widget line(
      String a,
      String b, {
      double size = 13,
      FontWeight w = FontWeight.w500,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(a, style: t(size, w)),
          Text(b, style: t(size, w)),
        ],
      ),
    );
    Widget dash() => const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1, color: Color(0x665A5048)),
    );
    return Stack(
      children: [
        Positioned(
          left: 72,
          top: 190,
          width: 253,
          height: 385,
          child: Transform.rotate(
            angle: 0.045,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF9EEDB), Color(0xFFE7D6BC)],
                ),
                boxShadow: [
                  BoxShadow(color: Color(0x66000000), blurRadius: 22),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Text('INDOMARET', style: t(18, FontWeight.w800)),
                    ),
                    Center(
                      child: Text(
                        'Point Kukusan, Depok\n18.12.2026, 19.42',
                        textAlign: TextAlign.center,
                        style: t(12, FontWeight.w500, soft),
                      ),
                    ),
                    dash(),
                    line('Indomie goreng x4', '12.400'),
                    line('Susu UHT 1L', '19.900'),
                    line('Roti tawar', '15.500'),
                    line('Sabun cuci piring', '16.400'),
                    dash(),
                    line('TOTAL', '64.200', size: 16, w: FontWeight.w800),
                    line('TUNAI', '70.000'),
                    const Spacer(),
                    Center(
                      child: Text(
                        'Terima kasih',
                        style: t(12, FontWeight.w500, soft),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

void main() {
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    final s = RenderKit.suffix(appearance);
    testWidgets('render Pindai $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      await kit.show(
        Theme(
          data: appearance == Appearance.duneDay
              ? DuneTheme.day
              : DuneTheme.night,
          child: DuneScanPage(
            camera: FakeScanCamera(
              sight: ReceiptSight.steady,
              preview: const _SampleReceipt(),
            ),
            pickGallery: () async => null,
          ),
        ),
      );
      await kit.shot('L10-$s');
    });
  }
}
