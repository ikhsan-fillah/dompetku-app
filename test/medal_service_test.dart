import 'package:dompetku_app/core/constant/app_constant.dart';
import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/migrations.dart';
import 'package:dompetku_app/features/medals/data/medal_repository.dart';
import 'package:dompetku_app/features/medals/models/medal.dart';
import 'package:dompetku_app/features/medals/services/medal_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Set<MedalKey> _eval(MedalFacts facts) => MedalService.evaluate(facts);

MonthStat _m(String month, {int income = 0, int expense = 0, int count = 0}) =>
    MonthStat(
      month: month,
      income: income,
      expense: expense,
      expenseCount: count,
    );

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

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('tanpa fakta tidak ada medali', () {
    expect(_eval(const MedalFacts()), isEmpty);
  });

  test('tikus-gurun: runtun 30 hari', () {
    expect(_eval(const MedalFacts(streak: 29)), isEmpty);
    expect(_eval(const MedalFacts(streak: 30)), {MedalKey.tikusGurun});
  });

  test('tetes-air: satu setoran positif', () {
    expect(_eval(const MedalFacts()), isNot(contains(MedalKey.tetesAir)));
    expect(_eval(const MedalFacts(hasDeposit: true)), {MedalKey.tetesAir});
  });

  test('cincin-air: tiga tujuan belum tercapai bersamaan', () {
    expect(_eval(const MedalFacts(unreachedGoals: 2)), isEmpty);
    expect(_eval(const MedalFacts(unreachedGoals: 3)), {MedalKey.cincinAir});
  });

  test('pintu-sietch: satu tujuan terisi 50%', () {
    expect(_eval(const MedalFacts(bestGoalPercent: 49)), isEmpty);
    expect(_eval(const MedalFacts(bestGoalPercent: 50)), {
      MedalKey.pintuSietch,
    });
  });

  test('maw-cacing: lewat batas lalu bulan berikutnya di bawah batas', () {
    const over = BudgetMonthResult(categoryId: 1, month: '2026-10', over: true);
    expect(
      _eval(
        const MedalFacts(
          budgetResults: [
            over,
            BudgetMonthResult(categoryId: 1, month: '2026-11', over: false),
          ],
        ),
      ),
      {MedalKey.mawCacing},
    );
    // Kategori lain, bulan tidak bersebelahan, atau masih lewat: tidak.
    expect(
      _eval(
        const MedalFacts(
          budgetResults: [
            over,
            BudgetMonthResult(categoryId: 2, month: '2026-11', over: false),
          ],
        ),
      ),
      isEmpty,
    );
    expect(
      _eval(
        const MedalFacts(
          budgetResults: [
            over,
            BudgetMonthResult(categoryId: 1, month: '2026-12', over: false),
          ],
        ),
      ),
      isEmpty,
    );
    expect(
      _eval(
        const MedalFacts(
          budgetResults: [
            over,
            BudgetMonthResult(categoryId: 1, month: '2026-11', over: true),
          ],
        ),
      ),
      isEmpty,
    );
  });

  test('thumper: empat aturan pengeluaran selesai', () {
    expect(_eval(const MedalFacts(settledRecurringRules: 3)), isEmpty);
    expect(_eval(const MedalFacts(settledRecurringRules: 4)), {
      MedalKey.thumper,
    });
  });

  test('bulan-kembar: rekap dua bulan berurutan dibuka, lintas tahun', () {
    expect(
      _eval(const MedalFacts(recapsOpened: {'2026-09', '2026-11'})),
      isEmpty,
    );
    expect(_eval(const MedalFacts(recapsOpened: {'2026-11', '2026-12'})), {
      MedalKey.bulanKembar,
    });
    expect(_eval(const MedalFacts(recapsOpened: {'2026-12', '2027-01'})), {
      MedalKey.bulanKembar,
    });
  });

  test('pisau-kris: 10 draf dibuang', () {
    expect(_eval(const MedalFacts(draftsDismissed: 9)), isEmpty);
    expect(_eval(const MedalFacts(draftsDismissed: 10)), {MedalKey.pisauKris});
  });

  test('kelelawar-cielago: 50 draf notifikasi dikonfirmasi', () {
    expect(_eval(const MedalFacts(notificationDraftsConfirmed: 49)), isEmpty);
    expect(_eval(const MedalFacts(notificationDraftsConfirmed: 50)), {
      MedalKey.kelelawarCielago,
    });
  });

  test('elang-gurun: pemasukan naik tiga kali berturut-turut', () {
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-08', income: 100),
            _m('2026-09', income: 200),
            _m('2026-10', income: 300),
          ],
        ),
      ),
      isEmpty,
    );
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-08', income: 100),
            _m('2026-09', income: 200),
            _m('2026-10', income: 300),
            _m('2026-11', income: 400),
          ],
        ),
      ),
      {MedalKey.elangGurun},
    );
    // Sama besar memutus, bulan bolong memutus.
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-08', income: 100),
            _m('2026-09', income: 200),
            _m('2026-10', income: 200),
            _m('2026-11', income: 400),
          ],
        ),
      ),
      isEmpty,
    );
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-07', income: 100),
            _m('2026-09', income: 200),
            _m('2026-10', income: 300),
            _m('2026-11', income: 400),
          ],
        ),
      ),
      isEmpty,
    );
  });

  test('ornitopter: anggaran Transportasi satu bulan di bawah batas', () {
    expect(
      _eval(
        const MedalFacts(
          budgetResults: [
            BudgetMonthResult(
              categoryId: 2,
              month: '2026-11',
              over: true,
              isTransport: true,
            ),
          ],
        ),
      ),
      isEmpty,
    );
    expect(
      _eval(
        const MedalFacts(
          budgetResults: [
            BudgetMonthResult(
              categoryId: 2,
              month: '2026-11',
              over: false,
              isTransport: true,
            ),
          ],
        ),
      ),
      {MedalKey.ornitopter},
    );
    expect(
      _eval(
        const MedalFacts(
          budgetResults: [
            BudgetMonthResult(categoryId: 1, month: '2026-11', over: false),
          ],
        ),
      ),
      isEmpty,
    );
  });

  test('trout-pasir: turun 20% dengan minimal 10 transaksi di kedua bulan', () {
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-10', expense: 1000000, count: 10),
            _m('2026-11', expense: 800000, count: 10),
          ],
        ),
      ),
      {MedalKey.troutPasir},
    );
    // 19,9% tidak cukup.
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-10', expense: 1000000, count: 10),
            _m('2026-11', expense: 801000, count: 10),
          ],
        ),
      ),
      isEmpty,
    );
    // Kurang dari 10 transaksi di salah satu bulan.
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-10', expense: 1000000, count: 9),
            _m('2026-11', expense: 500000, count: 10),
          ],
        ),
      ),
      isEmpty,
    );
    expect(
      _eval(
        MedalFacts(
          months: [
            _m('2026-10', expense: 1000000, count: 10),
            _m('2026-11', expense: 500000, count: 9),
          ],
        ),
      ),
      isEmpty,
    );
  });

  test('award dua kali tidak mengubah earned_at; kedua kali kosong', () async {
    final db = _Db();
    final repo = MedalRepositoryImpl(db);
    final first = await repo.award({
      MedalKey.tetesAir,
      MedalKey.tikusGurun,
    }, DateTime.utc(2026, 12, 1));
    expect(first, [MedalKey.tikusGurun, MedalKey.tetesAir]);

    final second = await repo.award({
      MedalKey.tetesAir,
      MedalKey.pisauKris,
    }, DateTime.utc(2026, 12, 20));
    expect(second, [MedalKey.pisauKris]);
    expect(await repo.award({MedalKey.tetesAir}, DateTime.utc(2027)), isEmpty);
    expect(await repo.award({}, DateTime.utc(2027)), isEmpty);

    final all = {for (final m in await repo.getAll()) m.key: m.earnedAt};
    expect(all[MedalKey.tetesAir], DateTime.utc(2026, 12, 1));
    expect(all[MedalKey.pisauKris], DateTime.utc(2026, 12, 20));
    expect(all.length, 3);
    await db.close();
  });

  test('semua kunci gambar unik', () {
    expect({for (final k in MedalKey.values) k.asset}.length, 12);
    expect(MedalKey.fromAsset('trout-pasir'), MedalKey.troutPasir);
    expect(MedalKey.fromAsset('tidak-ada'), isNull);
  });
}
