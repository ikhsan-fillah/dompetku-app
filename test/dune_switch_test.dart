import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  bool initial,
  ValueChanged<bool> onChanged, {
  bool reduce = false,
}) => MaterialApp(
  theme: DuneTheme.night,
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: Scaffold(
    body: Center(
      child: StatefulBuilder(
        builder: (context, setState) {
          return DuneSwitch(
            value: initial,
            onChanged: (v) {
              initial = v;
              onChanged(v);
              setState(() {});
            },
          );
        },
      ),
    ),
  ),
);

double _knobX(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(const ValueKey('dune-switch-knob'))).dx -
    tester.getTopLeft(find.byKey(const ValueKey('dune-switch-track'))).dx;

void main() {
  testWidgets('ukuran 48 × 28 dengan target ketuk minimal 44', (tester) async {
    await tester.pumpWidget(_app(false, (_) {}));
    expect(
      tester.getSize(find.byType(DuneSwitch)).height,
      greaterThanOrEqualTo(44),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('dune-switch-track'))),
      const Size(48, 28),
    );
  });

  testWidgets('ketuk mengubah nilai dan menggeser kenop', (tester) async {
    final values = <bool>[];
    await tester.pumpWidget(_app(false, values.add));
    expect(_knobX(tester), closeTo(4, 0.5));
    await tester.tap(find.byType(DuneSwitch));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(values, [true]);
    expect(_knobX(tester), closeTo(24, 0.5));
  });

  testWidgets('seret melewati tengah menyalakan', (tester) async {
    final values = <bool>[];
    await tester.pumpWidget(_app(false, values.add));
    await tester.drag(
      find.byKey(const ValueKey('dune-switch-knob')),
      const Offset(18, 0),
    );
    await tester.pumpAndSettle();
    expect(values, [true]);
  });

  testWidgets('seret pendek kembali tanpa mengubah nilai', (tester) async {
    final values = <bool>[];
    await tester.pumpWidget(_app(false, values.add));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('dune-switch-knob'))),
    );
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(4, 0));
    await gesture.moveBy(const Offset(4, 0));
    await tester.pump();
    final during = _knobX(tester);
    expect(during, greaterThan(4));
    expect(during, lessThan(14));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(values, isEmpty);
    expect(_knobX(tester), closeTo(4, 0.5));
  });

  testWidgets('pembaca layar: toggled dan aksi ketuk mengubah nilai sama', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final values = <bool>[];
    await tester.pumpWidget(_app(false, values.add));
    final node = tester.getSemantics(find.byType(DuneSwitch));
    expect(node.hasFlag(SemanticsFlag.hasToggledState), isTrue);
    expect(node.hasFlag(SemanticsFlag.isToggled), isFalse);
    tester.semantics.tap(find.semantics.byFlag(SemanticsFlag.hasToggledState));
    await tester.pumpAndSettle();
    expect(values, [true]);
    expect(
      tester
          .getSemantics(find.byType(DuneSwitch))
          .hasFlag(SemanticsFlag.isToggled),
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('versi diam: kenop pindah langsung', (tester) async {
    await tester.pumpWidget(_app(false, (_) {}, reduce: true));
    await tester.tap(find.byType(DuneSwitch));
    await tester.pump();
    expect(_knobX(tester), closeTo(24, 0.5));
  });

  testWidgets('nonaktif tidak bisa diubah', (tester) async {
    var changed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: DuneTheme.night,
        home: Scaffold(
          body: Center(child: DuneSwitch(value: false, onChanged: null)),
        ),
      ),
    );
    await tester.tap(find.byType(DuneSwitch));
    await tester.pumpAndSettle();
    expect(changed, isFalse);
  });
}
