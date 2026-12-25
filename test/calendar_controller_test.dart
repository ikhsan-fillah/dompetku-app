import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/features/calendar/controllers/calendar_controller.dart';
import 'package:dompetku_app/features/calendar/data/no_spend_repository.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class FakeTransactions implements TransactionRepository {
  FakeTransactions(this.items);
  final List<TransactionModel> items;

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => items;

  @override
  Future<DateTime?> firstTransactionDate() async => items.isEmpty
      ? null
      : items
            .map((t) => t.transactionDate)
            .reduce((a, b) => a.isBefore(b) ? a : b);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeNoSpend implements NoSpendRepository {
  final days = <DateTime>{};
  bool failNext = false;

  @override
  Future<Set<DateTime>> getAll() async => {...days};

  @override
  Future<void> add(DateTime day, {required DateTime at}) async {
    if (failNext) throw StateError('gagal');
    days.add(DateTime(day.year, day.month, day.day));
  }

  @override
  Future<void> remove(DateTime day) async =>
      days.remove(DateTime(day.year, day.month, day.day));
}

TransactionModel expense(DateTime date, int amount, {String title = 'Makan'}) =>
    TransactionModel(
      type: TransactionType.expense,
      title: title,
      amount: amount,
      transactionDate: date,
      categoryId: 1,
      createdAt: date,
      updatedAt: date,
    );

void main() {
  final now = DateTime(2026, 12, 23, 10);
  late FakeNoSpend noSpend;
  late CalendarController controller;

  Future<void> boot(List<TransactionModel> items) async {
    noSpend = FakeNoSpend();
    controller = CalendarController(
      FakeTransactions(items),
      noSpend,
      clock: () => now,
    );
    Get.put(controller);
    await Future<void>.delayed(Duration.zero);
    await controller.load();
  }

  tearDown(Get.reset);

  test(
    'memuat bulan berjalan, memilih hari ini, dan menghitung runtun',
    () async {
      await boot([
        expense(DateTime(2026, 12, 21), 20000),
        expense(DateTime(2026, 12, 22), 30000),
        expense(DateTime(2026, 12, 23), 10000),
      ]);
      expect(controller.state.value.status, ResourceStatus.success);
      expect(controller.state.value.data, hasLength(31));
      expect(controller.selected.value, DateTime(2026, 12, 23));
      expect(controller.streak.value, 3);
      expect(controller.selectedDay?.spent, 10000);
    },
  );

  test(
    'menambal hari kosong menyambung runtun, urungkan memutusnya lagi',
    () async {
      await boot([
        expense(DateTime(2026, 12, 18), 20000),
        expense(DateTime(2026, 12, 20), 30000),
        expense(DateTime(2026, 12, 21), 30000),
        expense(DateTime(2026, 12, 22), 30000),
      ]);
      expect(controller.streak.value, 3);
      final gap = controller.state.value.data!.firstWhere(
        (d) => d.date == DateTime(2026, 12, 19),
      );
      expect(gap.canPatch, isTrue);

      expect(await controller.patch(gap), isTrue);
      expect(controller.streak.value, 5);
      final patched = controller.state.value.data!.firstWhere(
        (d) => d.date == DateTime(2026, 12, 19),
      );
      expect(patched.noSpend, isTrue);

      expect(await controller.unpatch(patched), isTrue);
      expect(controller.streak.value, 3);
    },
  );

  test(
    'hari depan dan hari sebelum catatan pertama tidak bisa ditambal',
    () async {
      await boot([expense(DateTime(2026, 12, 10), 20000)]);
      final days = controller.state.value.data!;
      final future = days.firstWhere((d) => d.date == DateTime(2026, 12, 25));
      final before = days.firstWhere((d) => d.date == DateTime(2026, 12, 5));
      expect(await controller.patch(future), isFalse);
      expect(await controller.patch(before), isFalse);
      expect(noSpend.days, isEmpty);
    },
  );

  test(
    'pindah bulan: mundur memilih hari terakhir, maju berhenti di bulan ini',
    () async {
      await boot([expense(DateTime(2026, 11, 12), 20000)]);
      expect(controller.canGoNext, isFalse);
      await controller.nextMonth();
      expect(controller.month.value, DateTime(2026, 12));

      await controller.previousMonth();
      expect(controller.month.value, DateTime(2026, 11));
      expect(controller.state.value.data, hasLength(30));
      expect(controller.selected.value, DateTime(2026, 11, 30));
      expect(controller.canGoNext, isTrue);

      await controller.nextMonth();
      expect(controller.month.value, DateTime(2026, 12));
      expect(controller.selected.value, DateTime(2026, 12, 23));
    },
  );

  test(
    'gagal menyimpan tambalan mengisi pesan dan tidak memuat ulang',
    () async {
      await boot([expense(DateTime(2026, 12, 10), 20000)]);
      final gap = controller.state.value.data!.firstWhere(
        (d) => d.date == DateTime(2026, 12, 15),
      );
      noSpend.failNext = true;
      expect(await controller.patch(gap), isFalse);
      expect(controller.actionError.value, isNotNull);
      expect(noSpend.days, isEmpty);
    },
  );

  test(
    'tanpa transaksi: bulan tetap tampil, tidak ada yang bisa ditambal',
    () async {
      await boot(const []);
      expect(controller.state.value.status, ResourceStatus.success);
      expect(controller.state.value.data!.any((d) => d.canPatch), isFalse);
      expect(controller.streak.value, 0);
    },
  );

  test('bulan berjalan ikut pindah saat bulan berganti', () async {
    var clock = DateTime(2026, 11, 30, 23);
    final follower = CalendarController(
      FakeTransactions(const []),
      FakeNoSpend(),
      clock: () => clock,
    );
    await follower.load();
    clock = DateTime(2026, 12, 1, 1);
    await follower.load();
    expect(follower.month.value, DateTime(2026, 12));

    await follower.previousMonth();
    await follower.load();
    expect(follower.month.value, DateTime(2026, 11));
  });
}
