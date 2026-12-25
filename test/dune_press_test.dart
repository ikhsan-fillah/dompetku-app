import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_button.dart';
import 'package:dompetku_app/core/widgets/dune/dune_press.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  theme: DuneTheme.night,
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: Scaffold(body: Center(child: child)),
);

double _scale(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find.descendant(
      of: find.byType(DunePress),
      matching: find.byType(Transform),
    ),
  );
  return transform.transform.storage[0];
}

void main() {
  testWidgets('menekan mengecil ke 0,96 lalu kembali dengan pegas', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        DunePress(
          onTap: () => taps++,
          child: const SizedBox(width: 120, height: 52, child: Text('Simpan')),
        ),
      ),
    );
    expect(_scale(tester), 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Simpan')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_scale(tester), closeTo(0.96, 0.01));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, 0.001));
    expect(taps, 1);
  });

  testWidgets('dibatalkan (jari bergeser keluar): kembali tanpa ketuk', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        DunePress(
          onTap: () => taps++,
          child: const SizedBox(width: 120, height: 52, child: Text('Simpan')),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Simpan')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.moveBy(const Offset(0, 300));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, 0.001));
    expect(taps, 0);
  });

  testWidgets('nonaktif tidak bergerak dan tidak bergetar', (tester) async {
    await tester.pumpWidget(
      _app(
        const DunePress(
          onTap: null,
          child: SizedBox(width: 120, height: 52, child: Text('Simpan')),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Simpan')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_scale(tester), 1);
    await gesture.up();
  });

  testWidgets('versi diam: tidak mengecil', (tester) async {
    await tester.pumpWidget(
      _app(
        DunePress(
          onTap: () {},
          child: const SizedBox(width: 120, height: 52, child: Text('Simpan')),
        ),
        reduce: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Simpan')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_scale(tester), 1);
    await gesture.up();
  });

  testWidgets('DuneButton memakai DunePress dan targetnya minimal 44', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(DuneButton(label: 'Simpan', onPressed: () => taps++)),
    );
    expect(find.byType(DunePress), findsOneWidget);
    expect(
      tester.getSize(find.byType(DuneButton)).height,
      greaterThanOrEqualTo(44),
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });
}
