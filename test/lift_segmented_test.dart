import 'package:dompetku_app/core/theme/app_colors.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/haptics.dart';
import 'package:dompetku_app/core/widgets/lift_segmented.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Center(child: SizedBox(width: 300, child: child)),
  ),
);

const _segments = [
  LiftSegment<int>(value: 0, label: 'Pengeluaran', color: AppColors.spend),
  LiftSegment<int>(value: 1, label: 'Pemasukan', color: AppColors.earn),
  LiftSegment<int>(value: 2, label: 'Anggaran', color: AppColors.ink),
];

void main() {
  group('liftSegmentIndexForX', () {
    test('membagi lebar sama rata', () {
      expect(liftSegmentIndexForX(0, 300, 3), 0);
      expect(liftSegmentIndexForX(99, 300, 3), 0);
      expect(liftSegmentIndexForX(100, 300, 3), 1);
      expect(liftSegmentIndexForX(299, 300, 3), 2);
    });

    test('dijepit saat jari keluar wadah', () {
      expect(liftSegmentIndexForX(-40, 300, 3), 0);
      expect(liftSegmentIndexForX(900, 300, 3), 2);
    });

    test('kasus tepi aman', () {
      expect(liftSegmentIndexForX(10, 0, 3), 0);
      expect(liftSegmentIndexForX(10, 300, 1), 0);
    });
  });

  group('LiftSegmented', () {
    testWidgets('ketuk memilih opsi', (tester) async {
      int? picked;
      await tester.pumpWidget(
        _host(
          LiftSegmented<int>(
            segments: _segments,
            selected: 0,
            onChanged: (v) => picked = v,
          ),
        ),
      );
      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();
      expect(picked, 1);
    });

    testWidgets('mengetuk opsi yang sudah aktif tidak memanggil onChanged', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        _host(
          LiftSegmented<int>(
            segments: _segments,
            selected: 0,
            onChanged: (_) => calls++,
          ),
        ),
      );
      await tester.tap(find.text('Pengeluaran'));
      await tester.pumpAndSettle();
      expect(calls, 0);
    });

    testWidgets('geser mendatar tanpa mengangkat jari memilih segmen akhir', (
      tester,
    ) async {
      int? picked;
      await tester.pumpWidget(
        _host(
          LiftSegmented<int>(
            segments: _segments,
            selected: 0,
            onChanged: (v) => picked = v,
          ),
        ),
      );
      final start = tester.getCenter(find.text('Pengeluaran'));
      final end = tester.getCenter(find.text('Anggaran'));
      final gesture = await tester.startGesture(start);
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(picked, 2);
    });

    testWidgets('wadah tidak ikut membesar saat thumb terangkat', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          LiftSegmented<int>(
            segments: _segments,
            selected: 0,
            onChanged: (_) {},
          ),
        ),
      );
      final before = tester.getSize(find.byType(LiftSegmented<int>));
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Pemasukan')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getSize(find.byType(LiftSegmented<int>)), before);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('Semantics menandai opsi terpilih', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          LiftSegmented<int>(
            segments: _segments,
            selected: 1,
            onChanged: (_) {},
          ),
        ),
      );
      expect(
        tester.getSemantics(find.text('Pemasukan')),
        matchesSemantics(
          label: 'Pemasukan',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          hasEnabledState: false,
        ),
      );
      handle.dispose();
    });
  });

  group('AppHaptics', () {
    final calls = <String>[];

    setUp(() {
      calls.clear();
      AppHaptics.enabled = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              calls.add(call.arguments as String);
            }
            return null;
          });
    });

    tearDown(() {
      AppHaptics.enabled = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets('pemetaan nama ke HapticFeedback', (tester) async {
      AppHaptics.sel();
      AppHaptics.lift();
      AppHaptics.press();
      await tester.pump();
      expect(calls, [
        'HapticFeedbackType.selectionClick',
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.mediumImpact',
      ]);
    });

    testWidgets('pola success dan error bertingkat', (tester) async {
      AppHaptics.success();
      await tester.pump(const Duration(milliseconds: 200));
      expect(calls, [
        'HapticFeedbackType.mediumImpact',
        'HapticFeedbackType.lightImpact',
      ]);
      calls.clear();
      AppHaptics.error();
      await tester.pump(const Duration(milliseconds: 400));
      expect(calls, List.filled(3, 'HapticFeedbackType.heavyImpact'));
    });

    testWidgets('enabled=false mematikan semua', (tester) async {
      AppHaptics.enabled = false;
      AppHaptics.sel();
      AppHaptics.success();
      await tester.pump(const Duration(milliseconds: 300));
      expect(calls, isEmpty);
    });
  });
}
