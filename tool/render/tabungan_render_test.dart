import 'dart:io';
import 'dart:ui' as ui;

import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/goals/controllers/goals_controller.dart';
import 'package:dompetku_app/features/goals/data/goal_repository.dart';
import 'package:dompetku_app/features/goals/models/goal_entry.dart';
import 'package:dompetku_app/features/goals/models/savings_goal.dart';
import 'package:dompetku_app/features/goals/pages/goals_page.dart';
import 'package:dompetku_app/features/goals/pages/dune_goals_page.dart';
import 'package:dompetku_app/features/goals/widgets/goal_sheets.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Goals implements GoalRepository {
  _Goals(this.items);

  final List<SavingsGoal> items;

  @override
  Future<List<SavingsGoal>> getAll() async => List.of(items);

  @override
  Future<SavingsGoal> move(
    SavingsGoal goal,
    int amount, {
    required DateTime at,
  }) async => goal.copyWith(savedAmount: goal.savedAmount + amount);

  @override
  Future<List<GoalEntry>> entries(int goalId) async => [
    GoalEntry(
      id: 2,
      goalId: goalId,
      amount: 500000,
      kind: GoalEntryKind.move,
      createdAt: DateTime(2026, 12, 1),
    ),
    GoalEntry(
      id: 1,
      goalId: goalId,
      amount: 3700000,
      kind: GoalEntryKind.opening,
      createdAt: DateTime(2026, 9, 1),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transactions implements TransactionRepository {
  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => [
    TransactionModel(
      type: TransactionType.income,
      title: 'Gaji',
      amount: 5000000,
      transactionDate: DateTime(2026, 11, 25),
      categoryId: 3,
      createdAt: DateTime(2026, 11, 25),
      updatedAt: DateTime(2026, 11, 25),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SavingsGoal _goal(
  int id,
  String name,
  String emoji,
  int saved,
  int target, {
  DateTime? date,
}) => SavingsGoal(
  id: id,
  name: name,
  emoji: emoji,
  targetAmount: target,
  savedAmount: saved,
  targetDate: date,
  createdAt: DateTime(2026, 9, 1),
  updatedAt: DateTime(2026, 12, 1),
);

final _three = [
  _goal(1, 'Laptop baru', '💻', 4200000, 9000000, date: DateTime(2027, 6, 30)),
  _goal(2, 'Dana darurat', '🛡️', 2750000, 5000000),
  _goal(3, 'Mudik Lebaran', '🎁', 600000, 1500000),
];

BuildContext _inner(WidgetTester tester) {
  final dune = find.byType(DuneGoalsPage);
  return tester.element(dune.evaluate().isNotEmpty ? dune : find.byType(GoalsPage));
}

void main() {
  tearDown(Get.reset);

  Future<void> loadFonts() async {
    for (final f in {
      'DuneManrope': [
        'assets/fonts/dune_manrope_500.ttf',
        'assets/fonts/dune_manrope_600.ttf',
        'assets/fonts/dune_manrope_700.ttf',
        'assets/fonts/dune_manrope_800.ttf',
      ],
      'DuneDisplay': ['assets/fonts/dune_display.ttf'],
      'DuneIkon': ['assets/fonts/DuneIkon.ttf'],
      'DuneSerif': ['assets/fonts/dune_serif_italic.ttf'],
      'packages/lucide_icons_flutter/Lucide': [
        'packages/lucide_icons_flutter/assets/lucide.ttf',
      ],
      'packages/lucide_icons_flutter/Lucide300': [
        'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf',
      ],
    }.entries) {
      final loader = FontLoader(f.key);
      for (final path in f.value) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final dir = Directory(Platform.environment['RENDER_OUT'] ?? '/tmp/render')
      ..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!);
  }

  Future<void> open(
    WidgetTester tester,
    Appearance appearance,
    List<SavingsGoal> goals,
  ) async {
    await loadFonts();
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    Get.put(
      GoalsController(
        _Goals(goals),
        transactions: _Transactions(),
        clock: () => DateTime(2026, 12, 15, 9),
      ),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              disableAnimations: true,
              padding: const EdgeInsets.only(top: 44),
              viewPadding: const EdgeInsets.only(top: 44),
            ),
            child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
          );
        },
        home: const GoalsPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String tag(Appearance a) => a == Appearance.duneDay ? 'siang' : 'malam';

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L20 ${appearance.name}', (tester) async {
      await open(tester, appearance, _three);
      await shot(tester, 'L20-${tag(appearance)}');
    });
    testWidgets('render L20 kipas ${appearance.name}', (tester) async {
      await open(tester, appearance, _three);
      await tester.tap(find.text('Lihat semua'));
      await tester.pumpAndSettle();
      await shot(tester, 'L20kipas-${tag(appearance)}');
    });
    testWidgets('render L20 balik ${appearance.name}', (tester) async {
      await open(tester, appearance, _three);
      await tester.tap(find.text('Laptop baru'));
      await tester.pumpAndSettle();
      await shot(tester, 'L20balik-${tag(appearance)}');
    });
    testWidgets('render L21 ${appearance.name}', (tester) async {
      await open(tester, appearance, _three);
      showGoalDepositSheet(
        _inner(tester),
        _three.first,
      );
      await tester.pumpAndSettle();
      await shot(tester, 'L21-${tag(appearance)}');
    });
    testWidgets('render L22 ${appearance.name}', (tester) async {
      await open(tester, appearance, _three);
      showGoalReachedDialog(
        _inner(tester),
        _goal(1, 'Laptop baru', '💻', 9000000, 9000000),
      );
      await tester.pumpAndSettle();
      await shot(tester, 'L22-${tag(appearance)}');
    });
    testWidgets('render L23 ${appearance.name}', (tester) async {
      await open(tester, appearance, _three);
      showGoalFormSheet(_inner(tester));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('goal-name')), 'Laptop baru');
      await tester.enterText(find.byKey(const Key('goal-target')), '9000000');
      await tester.enterText(find.byKey(const Key('goal-saved')), '600000');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await shot(tester, 'L23-${tag(appearance)}');
    });
    testWidgets('render L63 ${appearance.name}', (tester) async {
      await open(tester, appearance, const []);
      await shot(tester, 'L63-${tag(appearance)}');
    });
  }
}
