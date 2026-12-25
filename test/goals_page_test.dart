import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/features/goals/controllers/goals_controller.dart';
import 'package:dompetku_app/features/goals/data/goal_repository.dart';
import 'package:dompetku_app/features/goals/models/goal_entry.dart';
import 'package:dompetku_app/features/goals/models/savings_goal.dart';
import 'package:dompetku_app/features/goals/pages/goals_page.dart';
import 'package:dompetku_app/features/goals/widgets/goal_sheets.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/dune_asset.dart';

class _Goals implements GoalRepository {
  _Goals(this.items);

  final List<SavingsGoal> items;
  final moves = <int>[];
  final saved = <SavingsGoal>[];

  @override
  Future<List<SavingsGoal>> getAll() async => List.of(items);

  @override
  Future<int> insert(SavingsGoal goal) async {
    saved.add(goal);
    return 9;
  }

  @override
  Future<SavingsGoal> move(
    SavingsGoal goal,
    int amount, {
    required DateTime at,
  }) async {
    moves.add(amount);
    return goal.copyWith(savedAmount: goal.savedAmount + amount);
  }

  @override
  Future<List<GoalEntry>> entries(int goalId) async => [
    GoalEntry(
      id: 2,
      goalId: goalId,
      amount: 250000,
      kind: GoalEntryKind.move,
      createdAt: DateTime(2026, 12, 20),
    ),
    GoalEntry(
      id: 1,
      goalId: goalId,
      amount: 1000000,
      kind: GoalEntryKind.opening,
      createdAt: DateTime(2026, 12, 1),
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

SavingsGoal _goal({int saved = 1250000, int? percent}) => SavingsGoal(
  id: 1,
  name: 'Laptop baru',
  emoji: '💻',
  targetAmount: 10000000,
  savedAmount: saved,
  monthlyPercent: percent,
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

void main() {
  tearDown(Get.reset);

  late _Goals repository;

  Future<void> open(
    WidgetTester tester, {
    Appearance appearance = Appearance.classic,
    double textScale = 1,
    int? percent,
    List<SavingsGoal>? goals,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    repository = _Goals(goals ?? [_goal(percent: percent)]);
    Get.put(
      GoalsController(
        repository,
        transactions: _Transactions(),
        clock: () => DateTime(2026, 12, 15, 9),
      ),
    );
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const GoalsPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('klasik: setor dengan tombol ±100 rb dan riwayat tampil', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Laptop baru'), findsOneWidget);

    await tester.tap(find.text('Laptop baru'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.textContaining('Saldo awal'), findsOneWidget);
    expect(find.text('+Rp 250.000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('goal-step-plus')));
    await tester.tap(find.byKey(const Key('goal-step-plus')));
    await tester.tap(find.byKey(const Key('goal-step-minus')));
    await tester.pump();
    expect(find.text('100.000'), findsOneWidget);

    await tester.tap(find.byKey(const Key('goal-step-minus')));
    await tester.tap(find.byKey(const Key('goal-step-minus')));
    await tester.pump();
    // Tidak pernah di bawah nol.
    expect(find.text('100.000'), findsNothing);
  });

  testWidgets('klasik: dial persen menampilkan rencana per bulan', (
    tester,
  ) async {
    await open(tester, percent: 16);
    showGoalFormSheet(
      tester.element(find.byType(GoalsPage)),
      goal: _goal(percent: 16),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sisihkan tiap bulan'), findsOneWidget);
    expect(
      find.textContaining('16% pemasukan · sekitar Rp 800.000 per bulan'),
      findsOneWidget,
    );
  });

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        '${appearance.name} teks ${(scale * 100).round()}%: daftar, setor, dan form',
        (tester) async {
          await open(
            tester,
            appearance: appearance,
            textScale: scale,
            percent: 16,
          );
          expect(find.byType(DuneBackdrop), findsOneWidget);
          expect(
            findDuneAsset(
              appearance == Appearance.duneDay
                  ? 'gurun-siang-buram'
                  : 'gurun-malam-buram',
            ),
            findsOneWidget,
          );
          expect(find.text('Rp 1.250.000'), findsOneWidget);
          expect(find.text('13%'), findsOneWidget);
          expect(
            find.textContaining('Sisihkan Rp 800.000 per bulan'),
            findsOneWidget,
          );

          // Riwayat dibuka dari tombolnya di halaman, lalu lembar ditutup.
          await tester.tap(find.text('Riwayat'));
          await tester.pumpAndSettle();
          expect(find.textContaining('Saldo awal'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tapAt(const Offset(180, 20));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Setor'));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('goal-step-plus')));
          await tester.pump();
          await tester.enterText(
            find.byKey(const Key('goal-deposit')),
            '150000',
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          await tester.tap(find.text('Tambah setoran'));
          await tester.pumpAndSettle();
          expect(repository.moves, [150000]);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Dune: belum ada tujuan menampilkan ajakan membuat', (
    tester,
  ) async {
    await open(tester, appearance: Appearance.duneNight, goals: const []);
    expect(find.text('Belum ada tujuan tabungan'), findsOneWidget);
    await tester.tap(find.text('Buat tujuan'));
    await tester.pumpAndSettle();
    expect(find.text('Tujuan baru'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('form tujuan baru menyimpan persen rencana sisihkan', (
    tester,
  ) async {
    await open(tester, goals: const []);
    await tester.tap(find.text('Buat tujuan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Liburan');
    await tester.enterText(find.byKey(const Key('goal-target')), '5000000');
    await tester.drag(find.byKey(const Key('goal-plan')), const Offset(80, 0));
    await tester.pump();
    await tester.ensureVisible(find.text('Simpan tujuan'));
    await tester.tap(find.text('Simpan tujuan'));
    await tester.pumpAndSettle();
    expect(repository.saved.single.name, 'Liburan');
    expect(repository.saved.single.monthlyPercent, greaterThan(0));
  });
}
