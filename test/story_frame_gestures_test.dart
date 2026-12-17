import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/recap/widgets/story_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _frame() => MaterialApp(
  theme: AppTheme.light,
  home: StoryFrame(
    footer: 'footer',
    cards: [
      for (var i = 1; i <= 3; i++)
        StoryCard(
          background: Colors.white,
          foreground: Colors.black,
          child: Text('kartu $i'),
        ),
    ],
  ),
);

void main() {
  Offset right(WidgetTester t) {
    final size = t.getSize(find.byType(Scaffold));
    return Offset(size.width - 30, size.height / 2);
  }

  Offset left(WidgetTester t) =>
      Offset(30, t.getSize(find.byType(Scaffold)).height / 2);

  testWidgets('ketuk ujung kanan dan kiri memindah kartu', (tester) async {
    await tester.pumpWidget(_frame());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kartu 1'), findsOneWidget);
    await tester.tapAt(right(tester));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kartu 2'), findsOneWidget);
    await tester.tapAt(left(tester));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kartu 1'), findsOneWidget);
    await tester.pumpAndSettle(StoryFrame.cardDuration * 4);
  });

  testWidgets('tahan menjeda progres dan tidak memindah kartu saat dilepas', (
    tester,
  ) async {
    await tester.pumpWidget(_frame());
    await tester.pump(const Duration(milliseconds: 500));
    final g = await tester.startGesture(right(tester));
    await tester.pump(
      StoryFrame.holdToPause + const Duration(milliseconds: 50),
    );
    // Selama ditahan, melewati durasi kartu tidak memajukan apa pun.
    await tester.pump(StoryFrame.cardDuration * 2);
    expect(find.text('kartu 1'), findsOneWidget);
    await g.up();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('kartu 1'),
      findsOneWidget,
      reason: 'lepas setelah tahan bukan ketuk',
    );
    // Setelah dilepas timer jalan lagi dan kartu maju sendiri.
    await tester.pump(StoryFrame.cardDuration);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kartu 2'), findsOneWidget);
    await tester.pumpAndSettle(StoryFrame.cardDuration * 4);
  });

  testWidgets('geser kiri lebih dari 50 px memajukan, kanan memundurkan', (
    tester,
  ) async {
    await tester.pumpWidget(_frame());
    await tester.pump(const Duration(milliseconds: 500));
    final center = Offset(
      tester.getSize(find.byType(Scaffold)).width / 2,
      tester.getSize(find.byType(Scaffold)).height / 2,
    );
    await tester.dragFrom(center, const Offset(-120, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kartu 2'), findsOneWidget);
    await tester.dragFrom(center, const Offset(120, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kartu 1'), findsOneWidget);
    await tester.pumpAndSettle(StoryFrame.cardDuration * 4);
  });

  testWidgets('geser pendek di bawah 50 px tidak memindah kartu', (
    tester,
  ) async {
    await tester.pumpWidget(_frame());
    await tester.pump(const Duration(milliseconds: 500));
    final center = Offset(
      tester.getSize(find.byType(Scaffold)).width / 2,
      tester.getSize(find.byType(Scaffold)).height / 2,
    );
    await tester.dragFrom(center, const Offset(-30, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('kartu 1'), findsOneWidget);
    await tester.pumpAndSettle(StoryFrame.cardDuration * 4);
  });
}
