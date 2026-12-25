import 'package:dompetku_app/core/constant/app_constant.dart';
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/migrations.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/calendar/data/no_spend_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/drafts/models/draft_model.dart';
import 'package:dompetku_app/features/drafts/repositories/draft_repository.dart';
import 'package:dompetku_app/features/goals/data/goal_repository.dart';
import 'package:dompetku_app/features/goals/models/goal_entry.dart';
import 'package:dompetku_app/features/goals/models/savings_goal.dart';
import 'package:dompetku_app/features/medals/data/medal_repository.dart';
import 'package:dompetku_app/features/medals/models/medal.dart';
import 'package:dompetku_app/features/medals/services/medal_facts_loader.dart';
import 'package:dompetku_app/features/medals/services/medal_service.dart';
import 'package:dompetku_app/features/medals/services/medal_watcher.dart';
import 'package:dompetku_app/features/recurring/models/recurring_rule.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Db extends AppDatabase {
  Database? _db;

  @override
  Future<Database> get database async =>
      _db ??= await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: AppConstants.databaseVersion,
          onCreate: Migrations.onCreate,
          singleInstance: false,
        ),
      );

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

class _Tx implements TransactionRepository {
  _Tx(this.items);
  final List<TransactionModel> items;

  @override
  Future<List<TransactionModel>> getAll({dynamic range}) async => items;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Goals implements GoalRepository {
  _Goals(this.deposit);
  final bool deposit;

  @override
  Future<List<SavingsGoal>> getAll() async => [
    SavingsGoal(
      id: 1,
      name: 'Laptop',
      emoji: '💻',
      targetAmount: 1000,
      savedAmount: 600,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
  ];

  @override
  Future<List<GoalEntry>> entries(int goalId) async => [
    if (deposit)
      GoalEntry(
        goalId: goalId,
        amount: 600,
        kind: GoalEntryKind.move,
        createdAt: DateTime(2026, 12),
      ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoSpend implements NoSpendRepository {
  @override
  Future<Set<DateTime>> getAll() async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Drafts implements DraftRepository {
  @override
  Future<List<DraftModel>> getPending() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionModel _tx(
  TransactionType type,
  int amount,
  DateTime date, {
  int category = 1,
}) => TransactionModel(
  type: type,
  title: 't',
  amount: amount,
  transactionDate: date,
  categoryId: category,
  createdAt: date,
  updatedAt: date,
);

CategoryModel _category(int id, String name, {bool isDefault = false}) =>
    CategoryModel(
      id: id,
      name: name,
      type: TransactionType.expense,
      iconKey: 'x',
      colorValue: 0xFF000000,
      isDefault: isDefault,
      isFavorite: false,
      sortOrder: 1,
      isArchived: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

BudgetModel _budget(int category, DateTime start, DateTime end, int limit) =>
    BudgetModel(
      name: 'b',
      amountLimit: limit,
      categoryId: category,
      startDate: start,
      endDate: end,
      isArchived: false,
      createdAt: start,
      updatedAt: start,
    );

RecurringRule _rule(int id, {DateTime? last, RecurringType? type}) =>
    RecurringRule(
      id: id,
      name: 'r$id',
      type: type ?? RecurringType.expense,
      categoryId: 1,
      amount: 1000,
      frequency: RecurringFrequency.monthly,
      dayOfMonth: 1,
      startDate: DateTime(2026),
      mode: RecurringMode.ask,
      isActive: true,
      lastGeneratedOn: last,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  final now = DateTime(2026, 12, 23, 10);

  MedalFacts build({
    List<TransactionModel> transactions = const [],
    List<BudgetModel> budgets = const [],
    List<CategoryModel> categories = const [],
    List<SavingsGoal> goals = const [],
    Map<int, List<GoalEntry>> entries = const {},
    List<RecurringRule> rules = const [],
    Set<int> pending = const {},
  }) => MedalFactsBuilder.build(
    now: now,
    transactions: transactions,
    noSpend: const {},
    budgets: budgets,
    categories: categories,
    goals: goals,
    goalEntries: entries,
    rules: rules,
    pendingRuleIds: pending,
    recapsOpened: const {'2026-10'},
    draftsDismissed: 3,
    notificationDraftsConfirmed: 7,
  );

  group('MedalFactsBuilder', () {
    test('runtun, penghitung draf, dan rekap diteruskan', () {
      final facts = build(
        transactions: [
          for (var d = 21; d <= 23; d++)
            _tx(TransactionType.expense, 1000, DateTime(2026, 12, d)),
        ],
      );
      expect(facts.streak, 3);
      expect(facts.draftsDismissed, 3);
      expect(facts.notificationDraftsConfirmed, 7);
      expect(facts.recapsOpened, {'2026-10'});
    });

    test('tujuan: belum tercapai, persen terbaik, dan setoran', () {
      final done = SavingsGoal(
        id: 2,
        name: 'A',
        emoji: 'a',
        targetAmount: 100,
        savedAmount: 100,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      final open = SavingsGoal(
        id: 1,
        name: 'B',
        emoji: 'b',
        targetAmount: 1000,
        savedAmount: 499,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      final facts = build(
        goals: [done, open],
        entries: {
          1: [
            GoalEntry(
              goalId: 1,
              amount: 499,
              kind: GoalEntryKind.opening,
              createdAt: DateTime(2026),
            ),
          ],
        },
      );
      expect(facts.unreachedGoals, 1);
      expect(facts.bestGoalPercent, 100);
      expect(facts.hasDeposit, isFalse);

      final withDeposit = build(
        goals: [open],
        entries: {
          1: [
            GoalEntry(
              goalId: 1,
              amount: 10,
              kind: GoalEntryKind.move,
              createdAt: DateTime(2026),
            ),
          ],
        },
      );
      expect(withDeposit.hasDeposit, isTrue);
    });

    test('anggaran satu bulan: lewat batas, lalu di bawah; Transportasi', () {
      final facts = build(
        categories: [
          _category(1, 'Food'),
          _category(2, 'Transportation', isDefault: true),
        ],
        transactions: [
          _tx(TransactionType.expense, 150, DateTime(2026, 10, 5)),
          _tx(TransactionType.expense, 50, DateTime(2026, 11, 5)),
          _tx(TransactionType.expense, 40, DateTime(2026, 11, 6), category: 2),
        ],
        budgets: [
          _budget(1, DateTime(2026, 10), DateTime(2026, 10, 31), 100),
          _budget(1, DateTime(2026, 11), DateTime(2026, 11, 30), 100),
          _budget(2, DateTime(2026, 11), DateTime(2026, 11, 30), 100),
          // Rentang lintas bulan dan bulan berjalan tidak dihitung.
          _budget(1, DateTime(2026, 11, 15), DateTime(2026, 12, 14), 1),
          _budget(1, DateTime(2026, 12), DateTime(2026, 12, 31), 1),
        ],
      );
      final results = {
        for (final r in facts.budgetResults)
          '${r.categoryId}|${r.month}': (r.over, r.isTransport),
      };
      expect(results, {
        '1|2026-10': (true, false),
        '1|2026-11': (false, false),
        '2|2026-11': (false, true),
      });
    });

    test('tagihan berulang: sudah tercatat dan tanpa draf menunggu', () {
      final facts = build(
        rules: [
          _rule(1, last: DateTime(2026, 11)),
          _rule(2, last: DateTime(2026, 11)),
          _rule(3), // belum pernah tercatat
          _rule(4, last: DateTime(2026, 11), type: RecurringType.income),
        ],
        pending: {2},
      );
      expect(facts.settledRecurringRules, 1);
    });

    test('bulan penuh: bulan berjalan tidak ikut', () {
      final facts = build(
        transactions: [
          _tx(TransactionType.income, 100, DateTime(2026, 10, 2)),
          _tx(TransactionType.expense, 10, DateTime(2026, 11, 2)),
          _tx(TransactionType.expense, 99, DateTime(2026, 12, 2)),
        ],
      );
      expect([for (final m in facts.months) m.month], ['2026-10', '2026-11']);
      expect(facts.months.last.expenseCount, 1);
    });
  });

  group('draftStats', () {
    test(
      'menghitung draf dibuang dan draf notifikasi yang dikonfirmasi',
      () async {
        final db = _Db();
        final database = await db.database;
        var n = 0;
        Future<void> draft(String source, String status, {int? rule}) =>
            database.insert('drafts', {
              'source': source,
              'kind': 'expense',
              'amount': 1000 + n,
              'detected_at': DateTime.utc(2026, 12, 1).toIso8601String(),
              'status': status,
              'dedupe_key': 'k${n++}',
              'needs_review': 0,
              'recurring_rule_id': rule,
            });
        await draft('GoPay', 'dismissed');
        await draft('GoPay', 'dismissed');
        await draft('GoPay', 'confirmed');
        await draft('Manual', 'confirmed');
        await draft('Recurring', 'confirmed', rule: 1);
        await draft('GoPay', 'pending');
        final stats = await MedalRepositoryImpl(db).draftStats();
        expect(stats.dismissed, 2);
        expect(stats.confirmedFromNotifications, 1);
        await db.close();
      },
    );
  });

  group('MedalWatcher', () {
    tearDown(Get.reset);

    Future<(MedalWatcher, List<List<MedalKey>>, MedalRepository, _Db)> make({
      bool deposit = true,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final db = _Db();
      final celebrations = <List<MedalKey>>[];
      final repository = MedalRepositoryImpl(db);
      final watcher = MedalWatcher(
        medals: repository,
        transactions: _Tx([
          for (var d = 1; d <= 30; d++)
            _tx(TransactionType.expense, 1000, DateTime(2026, 11, d)),
          for (var d = 1; d <= 23; d++)
            _tx(TransactionType.expense, 1000, DateTime(2026, 12, d)),
        ]),
        budgets: _Budgets(),
        categories: _Categories(),
        goals: _Goals(deposit),
        rules: () async => [],
        noSpend: _NoSpend(),
        drafts: _Drafts(),
        prefs: SharedPrefsService(),
        clock: () => now,
        celebrate: celebrations.add,
      );
      Get.put(watcher);
      return (watcher, celebrations, repository, db);
    }

    test('memberi medali sekali, merayakan satu kali, menandai baru', () async {
      final (watcher, celebrations, repository, db) = await make();
      final fresh = await watcher.check();
      // 53 hari beruntun, setoran, dan setengah jalan (60%).
      expect(fresh.toSet(), {
        MedalKey.tikusGurun,
        MedalKey.tetesAir,
        MedalKey.pintuSietch,
      });
      expect(celebrations, hasLength(1));
      expect(celebrations.single.toSet(), fresh.toSet());
      expect(watcher.newKeys, {'tikus-gurun', 'tetes-air', 'pintu-sietch'});

      expect(await watcher.check(), isEmpty);
      expect(celebrations, hasLength(1));
      expect((await repository.getAll()), hasLength(3));

      await watcher.markSeen();
      expect(watcher.newKeys, isEmpty);
      expect(await SharedPrefsService().getNewMedals(), isEmpty);
      await db.close();
    });

    test('tanpa setoran, medali tetes pertama belum diberikan', () async {
      final (watcher, _, _, db) = await make(deposit: false);
      final fresh = await watcher.check();
      expect(fresh, isNot(contains(MedalKey.tetesAir)));
      await db.close();
    });

    test(
      'membuka rekap dua bulan berurutan memberi medali Dua bulan',
      () async {
        final (watcher, _, _, db) = await make();
        await watcher.recapOpened(2026, 10);
        await watcher.recapOpened(2026, 11);
        expect(await SharedPrefsService().getRecapsOpened(), {
          '2026-10',
          '2026-11',
        });
        final all = await MedalRepositoryImpl(db).getAll();
        expect(all.map((m) => m.key), contains(MedalKey.bulanKembar));
        await db.close();
      },
    );
  });
}
