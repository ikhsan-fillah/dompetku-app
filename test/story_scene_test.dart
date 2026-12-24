import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_colors.dart';
import 'package:dompetku_app/features/recap/widgets/story_frame.dart';
import 'package:dompetku_app/features/recap/widgets/story_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

StoryFrame _frame({bool withScene = true}) => StoryFrame(
  footer: 'Tally · test',
  cards: [
    StoryCard(
      background: AppColors.ink,
      foreground: AppColors.paper,
      scene: withScene ? const StoryScene(StorySky.night, moon: true) : null,
      child: const Text('card 1'),
    ),
    StoryCard(
      background: AppColors.paper,
      foreground: AppColors.ink,
      scene: withScene
          ? const StoryScene(StorySky.dusk, medal: 'pintu-sietch')
          : null,
      child: const Text('card 2'),
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  Appearance appearance, {
  bool withScene = true,
}) async {
  SharedPreferences.setMockInitialValues({});
  final service = Get.put(AppearanceService(SharedPrefsService()));
  await service.select(appearance);
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: MaterialApp(home: _frame(withScene: withScene)),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  tearDown(Get.reset);

  testWidgets('klasik: tidak ada pemandangan di kartu', (tester) async {
    await _pump(tester, Appearance.classic);
    expect(find.byKey(const ValueKey('story-scene')), findsNothing);
  });

  testWidgets('Dune Malam: kartu pertama punya pemandangan dan bulan', (
    tester,
  ) async {
    await _pump(tester, Appearance.duneNight);
    expect(find.byKey(const ValueKey('story-scene')), findsOneWidget);
    expect(find.byKey(const ValueKey('story-scene-moon')), findsOneWidget);
    expect(find.text('card 1'), findsOneWidget);
  });

  testWidgets('Dune Siang: pemandangan ada, teks kartu tetap terbaca', (
    tester,
  ) async {
    await _pump(tester, Appearance.duneDay);
    expect(find.byKey(const ValueKey('story-scene')), findsOneWidget);
    expect(find.text('card 1'), findsOneWidget);
  });

  testWidgets('pindah kartu mengganti pemandangan dan medali', (tester) async {
    await _pump(tester, Appearance.duneNight);
    await tester.tapAt(const Offset(700, 800));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('card 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('story-scene-medal')), findsOneWidget);
    expect(find.byKey(const ValueKey('story-scene-moon')), findsNothing);
  });

  testWidgets('kartu tanpa scene di Dune tetap polos', (tester) async {
    await _pump(tester, Appearance.duneNight, withScene: false);
    expect(find.byKey(const ValueKey('story-scene')), findsNothing);
    expect(find.text('card 1'), findsOneWidget);
  });
}
