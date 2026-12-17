import 'package:dompetku_app/core/theme/app_colors.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/haptics.dart';
import 'package:dompetku_app/core/utils/new_item_signal.dart';
import 'package:dompetku_app/core/widgets/app_state_view.dart';
import 'package:dompetku_app/core/widgets/recorded_stamp.dart';
import 'package:dompetku_app/core/widgets/swipe_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: child),
);

void main() {
  tearDown(NewItemSignal.reset);

  group('NewItemSignal', () {
    test('mengembalikan true tepat sekali untuk id yang ditandai', () {
      NewItemSignal.markTransaction(7);
      expect(NewItemSignal.takeTransaction(8), isFalse);
      expect(NewItemSignal.takeTransaction(7), isTrue);
      expect(NewItemSignal.takeTransaction(7), isFalse);
    });
  });

  group('RecordedStamp', () {
    testWidgets('baris biasa tidak diberi cap', (tester) async {
      await tester.pumpWidget(
        _host(
          const RecordedStamp(
            transactionId: 1,
            color: AppColors.spend,
            child: SizedBox(height: 40, child: Text('baris')),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('TERCATAT'), findsNothing);
      expect(find.text('baris'), findsOneWidget);
    });

    testWidgets('baris baru: cap muncul sekali lalu hilang, ukuran tetap', (
      tester,
    ) async {
      NewItemSignal.markTransaction(5);
      const key = Key('row');
      await tester.pumpWidget(
        _host(
          const RecordedStamp(
            transactionId: 5,
            color: AppColors.spend,
            child: SizedBox(key: key, height: 40, width: 200),
          ),
        ),
      );
      final size = tester.getSize(find.byKey(key));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('TERCATAT'), findsOneWidget);
      expect(tester.getSize(find.byKey(key)), size);
      await tester.pump(RecordedStamp.total);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('TERCATAT'), findsNothing);
    });

    testWidgets('dibangun ulang tidak mengulang cap', (tester) async {
      NewItemSignal.markTransaction(9);
      Widget build() => _host(
        const RecordedStamp(
          transactionId: 9,
          color: AppColors.earn,
          child: SizedBox(height: 40, child: Text('x')),
        ),
      );
      await tester.pumpWidget(build());
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(build());
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('TERCATAT'), findsNothing);
    });
  });

  group('SwipeActions haptik ambang', () {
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

    testWidgets('getar ringan sekali saat melewati ambang, tidak sebelum', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          SwipeActions(
            onEdit: () {},
            onDelete: () {},
            child: const SizedBox(height: 60, width: 360, child: Text('kartu')),
          ),
        ),
      );
      final g = await tester.startGesture(tester.getCenter(find.text('kartu')));
      await g.moveBy(const Offset(-20, 0));
      await tester.pump();
      expect(calls, isEmpty, reason: 'belum melewati ambang');
      await g.moveBy(const Offset(-120, 0));
      await tester.pump();
      expect(calls, ['HapticFeedbackType.lightImpact']);
      await g.moveBy(const Offset(-10, 0));
      await tester.pump();
      expect(calls.length, 1, reason: 'tidak mengulang selama di atas ambang');
      await g.up();
      await tester.pumpAndSettle();
    });
  });

  group('AppEmptyView', () {
    testWidgets('teks dan ikon tetap, ukuran kotak ikon 64', (tester) async {
      await tester.pumpWidget(
        _host(
          const AppEmptyView(
            icon: Icons.inbox,
            title: 'Judul',
            message: 'Pesan',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Judul'), findsOneWidget);
      expect(find.text('Pesan'), findsOneWidget);
      expect(find.byIcon(Icons.inbox), findsOneWidget);
      final box = tester.getSize(
        find
            .ancestor(
              of: find.byIcon(Icons.inbox),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(box, const Size(64, 64));
    });

    testWidgets('gerak dikurangi: langsung tampil penuh', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _host(const AppEmptyView(icon: Icons.inbox, message: 'Pesan')),
        ),
      );
      await tester.pump();
      final opacity = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byIcon(Icons.inbox),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(opacity.opacity, 1);
    });
  });
}
