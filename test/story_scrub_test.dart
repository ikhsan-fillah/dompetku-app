import 'package:dompetku_app/features/recap/widgets/dune_story_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, List<int?> seen) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 100,
            child: StoryScrub(
              count: 10,
              left: 0,
              pitch: 30,
              builder: (context, active) {
                seen.add(active);
                return Text('aktif ${active ?? '-'}');
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('ketuk memilih titik, ketuk lagi melepas', (tester) async {
    final seen = <int?>[];
    await open(tester, seen);
    await tester.tapAt(const Offset(95, 20));
    await tester.pump();
    expect(find.text('aktif 3'), findsOneWidget);
    await tester.tapAt(const Offset(95, 20));
    await tester.pump();
    expect(find.text('aktif -'), findsOneWidget);
  });

  testWidgets('menyusuri dengan jari berpindah titik demi titik', (
    tester,
  ) async {
    final seen = <int?>[];
    await open(tester, seen);
    final gesture = await tester.startGesture(const Offset(10, 20));
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(100, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(seen.whereType<int>().toSet(), containsAll([1, 5]));
    expect(find.text('aktif 5'), findsOneWidget);
  });

  testWidgets('di luar ujung dibatasi ke titik pertama dan terakhir', (
    tester,
  ) async {
    final seen = <int?>[];
    await open(tester, seen);
    await tester.tapAt(const Offset(299, 20));
    await tester.pump();
    expect(find.text('aktif 9'), findsOneWidget);
  });
}
