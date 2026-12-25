import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_sheen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, {bool reduce = false}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: DuneTheme.night,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: child!,
        ),
        home: const Center(
          child: SizedBox(width: 300, height: 160, child: DuneSheen()),
        ),
      ),
    );

double _progress(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<DuneSheenPainter>()
    .single
    .progress
    .value;

/// Banyaknya sapuan yang mulai selama [seconds] detik.
Future<int> _sweeps(WidgetTester tester, int seconds) async {
  var count = 0;
  var moving = false;
  for (var i = 0; i < seconds * 4; i++) {
    await tester.pump(const Duration(milliseconds: 250));
    final v = _progress(tester);
    final now = v > 0 && v < 1;
    if (now && !moving) count++;
    moving = now;
  }
  return count;
}

void main() {
  testWidgets('menyapu sekitar 30 detik lalu diam; sentuhan membangunkan', (
    tester,
  ) async {
    await _pump(tester);
    // Belum ada bingkai selama menunggu, jadi pumpAndSettle tidak menggantung.
    await tester.pumpAndSettle();
    expect(await _sweeps(tester, 40), DuneSheen.sweeps);
    expect(await _sweeps(tester, 10), 0);
    await tester.tapAt(const Offset(5, 5));
    expect(await _sweeps(tester, 8), 1);
  });

  testWidgets('kurangi gerak: tidak pernah jalan', (tester) async {
    await _pump(tester, reduce: true);
    await tester.tapAt(const Offset(5, 5));
    expect(await _sweeps(tester, 10), 0);
  });

  testWidgets('berhenti saat app di latar belakang', (tester) async {
    await _pump(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(_progress(tester), greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(await _sweeps(tester, 10), 0);
    expect(_progress(tester), 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(await _sweeps(tester, 6), 1);
  });
}
