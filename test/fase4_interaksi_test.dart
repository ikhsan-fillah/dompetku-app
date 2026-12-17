import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/budget_status.dart';
import 'package:dompetku_app/core/utils/haptics.dart';
import 'package:dompetku_app/core/widgets/app_progress_bar.dart';
import 'package:dompetku_app/core/widgets/level_shake.dart';
import 'package:dompetku_app/features/dashboard/models/expense_slice.dart';
import 'package:dompetku_app/features/dashboard/widgets/expense_donut.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: SingleChildScrollView(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

ExpenseSlice _slice(int id, String name, int amount) => ExpenseSlice(
  categoryId: id,
  name: name,
  colorValue: 0xFFE57373,
  amount: amount,
  percent: 0,
);

void main() {
  group('levelCrossedUp', () {
    test('hanya mengembalikan level saat naik', () {
      expect(
        levelCrossedUp(BudgetLevel.safe, BudgetLevel.warning),
        BudgetLevel.warning,
      );
      expect(
        levelCrossedUp(BudgetLevel.warning, BudgetLevel.exceeded),
        BudgetLevel.exceeded,
      );
      expect(
        levelCrossedUp(BudgetLevel.critical, BudgetLevel.critical),
        isNull,
      );
      expect(levelCrossedUp(BudgetLevel.exceeded, BudgetLevel.safe), isNull);
    });
  });

  group('LevelShake', () {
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
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    Widget build(BudgetLevel level) => MaterialApp(
      home: Scaffold(
        body: LevelShake(
          level: level,
          child: const SizedBox(key: Key('card'), width: 100, height: 40),
        ),
      ),
    );

    testWidgets('tidak bergetar saat pertama dibangun', (tester) async {
      await tester.pumpWidget(build(BudgetLevel.exceeded));
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, isEmpty);
    });

    testWidgets('naik level: bergeser lalu kembali, dengan haptik', (
      tester,
    ) async {
      await tester.pumpWidget(build(BudgetLevel.safe));
      final origin = tester.getTopLeft(find.byKey(const Key('card')));
      await tester.pumpWidget(build(BudgetLevel.warning));
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester.getTopLeft(find.byKey(const Key('card'))).dx,
        isNot(origin.dx),
      );
      await tester.pump(LevelShake.duration);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getTopLeft(find.byKey(const Key('card'))), origin);
      expect(calls, List.filled(2, 'HapticFeedbackType.heavyImpact'));
    });

    testWidgets('turun level tidak bergetar', (tester) async {
      await tester.pumpWidget(build(BudgetLevel.critical));
      await tester.pumpWidget(build(BudgetLevel.safe));
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, isEmpty);
    });
  });

  group('AppProgressBar', () {
    testWidgets('lebar isi tidak pernah melebihi wadah selama animasi', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(const SizedBox(width: 200, child: AppProgressBar(value: 1))),
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        final fill = tester.getSize(find.byType(FractionallySizedBox));
        expect(fill.width, lessThanOrEqualTo(200.0 + 0.01));
      }
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(FractionallySizedBox)).width, 200);
    });
  });

  group('ExpenseDonut', () {
    testWidgets('tekan-tahan lalu seret menyorot segmen berbeda', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          ExpenseDonut(
            slices: [_slice(1, 'Makanan', 500), _slice(2, 'Belanja', 500)],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final donut = find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == 136 && w.height == 136,
      );
      final box = tester.getRect(donut);
      // Segmen pertama: sisi kanan cincin; kedua: sisi kiri cincin.
      final right = Offset(box.right - 14, box.center.dy);
      final left = Offset(box.left + 14, box.center.dy);
      final g = await tester.startGesture(right);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      expect(find.text('50%'), findsWidgets);
      await g.moveTo(left);
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
      expect(find.text('Total'), findsNothing);
    });

    testWidgets('gerak dikurangi: digambar penuh sejak awal', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _host(ExpenseDonut(slices: [_slice(1, 'Makanan', 500)])),
        ),
      );
      await tester.pump();
      expect(find.text('Makanan'), findsOneWidget);
    });
  });
}
