import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/lift_segmented.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _segments = [
  LiftSegment<int>(value: 0, label: 'Keluar', color: Color(0xFFF29A4A)),
  LiftSegment<int>(value: 1, label: 'Masuk', color: Color(0xFF7CC8F4)),
  LiftSegment<int>(value: 2, label: 'Anggaran', color: Color(0xFFD9B26A)),
];

Widget _host(
  int selected,
  ValueChanged<int> onChanged, {
  bool reduce = false,
}) => MaterialApp(
  theme: DuneTheme.night,
  builder: (context, c) => DuneScopeForTest(child: c!, reduce: reduce),
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 300,
        child: LiftSegmented<int>(
          segments: _segments,
          selected: selected,
          onChanged: onChanged,
        ),
      ),
    ),
  ),
);

class DuneScopeForTest extends StatelessWidget {
  const DuneScopeForTest({
    super.key,
    required this.child,
    required this.reduce,
  });

  final Widget child;
  final bool reduce;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: child,
  );
}

double _lensLeft(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const ValueKey('lens-thumb'))).dx;
double _lensWidth(WidgetTester tester) =>
    tester.getSize(find.byKey(const ValueKey('lens-thumb'))).width;

void main() {
  testWidgets('Dune: ada lensa dan lapisan teks kedua yang dipotong', (
    tester,
  ) async {
    await tester.pumpWidget(_host(0, (_) {}));
    expect(find.byKey(const ValueKey('lens-thumb')), findsOneWidget);
    expect(find.byKey(const ValueKey('lens-labels-active')), findsOneWidget);
    // Tiap label muncul dua kali: dasar dan lapisan lensa.
    expect(find.text('Keluar'), findsNWidgets(2));
  });

  testWidgets('ketuk memilih dan lensa menggelincir ke segmen itu', (
    tester,
  ) async {
    int? picked;
    var selected = 0;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        theme: DuneTheme.night,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: StatefulBuilder(
                builder: (context, setState) {
                  set = setState;
                  return LiftSegmented<int>(
                    segments: _segments,
                    selected: selected,
                    onChanged: (v) {
                      picked = v;
                      set(() => selected = v);
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    final start = _lensLeft(tester);
    await tester.tap(find.text('Anggaran').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final mid = _lensLeft(tester);
    expect(mid, greaterThan(start));
    await tester.pumpAndSettle();
    expect(picked, 2);
    expect(_lensLeft(tester), greaterThan(mid));
    expect(_lensLeft(tester), closeTo(start + 2 * (300 - 6) / 3, 2));
  });

  testWidgets('lensa melar saat bergerak cepat, lalu kembali normal', (
    tester,
  ) async {
    await tester.pumpWidget(_host(0, (_) {}));
    final rest = _lensWidth(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('lens-thumb'))),
    );
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 40));
    expect(_lensWidth(tester), greaterThan(rest));
    await tester.pumpAndSettle();
    expect(_lensWidth(tester), closeTo(rest, 0.5));
  });

  testWidgets('versi diam: lensa pindah langsung', (tester) async {
    var selected = 0;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        theme: DuneTheme.night,
        builder: (context, c) => DuneScopeForTest(reduce: true, child: c!),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: StatefulBuilder(
                builder: (context, setState) {
                  set = setState;
                  return LiftSegmented<int>(
                    segments: _segments,
                    selected: selected,
                    onChanged: (v) => set(() => selected = v),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    final start = _lensLeft(tester);
    await tester.tap(find.text('Masuk').first);
    await tester.pump();
    await tester.pump();
    expect(_lensLeft(tester), closeTo(start + (300 - 6) / 3, 1));
  });
}
