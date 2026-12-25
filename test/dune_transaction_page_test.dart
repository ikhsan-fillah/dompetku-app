import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/i18n/app_translations.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/widgets/dune/dune_ring_chip.dart';
import 'package:dompetku_app/core/widgets/motion.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_form_controller.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/pages/dune_transaction_list_page.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/transaction/services/transaction_list_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'support/dune_asset.dart';

final _now = DateTime.now();
final _noon = DateTime(_now.year, _now.month, _now.day, 12);

class _Transactions implements TransactionRepository {
  _Transactions(this.items);

  final List<TransactionModel> items;
  final deleted = <int>[];

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => [
    for (final item in items)
      if (range == null || range.contains(item.transactionDate)) item,
  ];

  @override
  Future<int> insert(TransactionModel transaction) async {
    final id = items.fold(0, (m, e) => e.id! > m ? e.id! : m) + 1;
    items.add(
      TransactionModel(
        id: id,
        type: transaction.type,
        title: transaction.title,
        amount: transaction.amount,
        transactionDate: transaction.transactionDate,
        categoryId: transaction.categoryId,
        createdAt: transaction.createdAt,
        updatedAt: transaction.updatedAt,
      ),
    );
    return id;
  }

  @override
  Future<void> delete(int id) async {
    deleted.add(id);
    items.removeWhere((item) => item.id == id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _cat(1, 'Makanan', TransactionType.expense),
    _cat(3, 'Gaji', TransactionType.income),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  _Budgets(this.items);

  final List<BudgetModel> items;

  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async =>
      items;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CategoryModel _cat(int id, String name, TransactionType type) => CategoryModel(
  id: id,
  name: name,
  type: type,
  iconKey: 'restaurant',
  colorValue: 0xFFE57373,
  isDefault: false,
  isFavorite: false,
  sortOrder: id,
  isArchived: false,
  createdAt: _now,
  updatedAt: _now,
);

TransactionModel _tx(
  int id,
  TransactionType type,
  String title,
  int amount,
  int categoryId,
  DateTime date,
) => TransactionModel(
  id: id,
  type: type,
  title: title,
  amount: amount,
  transactionDate: date,
  categoryId: categoryId,
  createdAt: date,
  updatedAt: date,
);

List<TransactionModel> _sample() => [
  _tx(1, TransactionType.expense, 'Kopi', 25000, 1, _noon),
  _tx(2, TransactionType.expense, 'Bensin', 50000, 1, _noon),
  _tx(
    3,
    TransactionType.income,
    'Gaji',
    5000000,
    3,
    _noon.subtract(const Duration(days: 1)),
  ),
];

Future<_Transactions> _open(
  WidgetTester tester, {
  required bool day,
  double scale = 1,
  List<TransactionModel>? items,
  List<BudgetModel> budgets = const [],
  Size size = const Size(360, 780),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final repository = _Transactions(items ?? _sample());
  Get.put(
    TransactionController(
      repository,
      categories: _Categories(),
      budgets: _Budgets(budgets),
    ),
  );
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: const Locale('id', 'ID'),
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: DuneScope(isDay: day, child: const DuneTransactionListPage()),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  tearDown(Get.reset);

  for (final day in [false, true]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'daftar tampil tanpa meluap (${day ? 'Siang' : 'Malam'}, teks ${(scale * 100).round()}%)',
        (tester) async {
          await _open(tester, day: day, scale: scale);
          expect(
            findDuneAsset(day ? 'gurun-siang' : 'gurun-senja'),
            findsOneWidget,
          );
          expect(find.text('Kopi'), findsOneWidget);
          expect(find.text('Bensin'), findsOneWidget);
          expect(find.text('Gaji'), findsWidgets);
          // Judul hari memuat pengeluaran hari itu (Kopi + Bensin).
          expect(find.textContaining('Keluar 75.000'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('jatah hari ini tampil bila ada anggaran aktif', (tester) async {
    final budget = BudgetModel(
      id: 1,
      name: 'Bulan ini',
      amountLimit: 3000000,
      startDate: DateTime(_now.year, _now.month, 1),
      endDate: DateTime(_now.year, _now.month + 1, 0),
      isArchived: false,
      createdAt: _now,
      updatedAt: _now,
    );
    await _open(tester, day: false, budgets: [budget]);
    expect(find.text('Jatah hari ini masih'), findsOneWidget);
    expect(find.textContaining('Rp'), findsWidgets);
  });

  testWidgets('tanpa anggaran tidak ada kartu jatah', (tester) async {
    await _open(tester, day: false);
    expect(find.text('Jatah hari ini masih'), findsNothing);
  });

  testWidgets('chip jenis menyaring daftar', (tester) async {
    await _open(tester, day: false);
    final chip = find.widgetWithText(DuneRingChip, 'Pemasukan');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      Get.find<TransactionController>().filter.value,
      TransactionTypeFilter.income,
    );
    expect(find.text('Gaji'), findsWidgets);
    expect(find.text('Kopi'), findsNothing);
  });

  // Hasil kosong karena kriteria tidak boleh menjebak: kolom cari, tombol
  // saring, chip, dan jalan mengatur ulang harus tetap ada.
  for (final day in [false, true]) {
    testWidgets('tanpa hasil: kriteria masih bisa dilepas '
        '(${day ? 'Siang' : 'Malam'})', (tester) async {
      await _open(tester, day: day);
      final c = Get.find<TransactionController>();

      // 1. Kata cari tak cocok.
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);
      expect(find.byIcon(DuneIcons.filter), findsOneWidget);
      expect(find.widgetWithText(DuneRingChip, 'Semua'), findsOneWidget);
      expect(find.widgetWithText(DuneRingChip, 'Pengeluaran'), findsOneWidget);
      expect(find.widgetWithText(DuneRingChip, 'Pemasukan'), findsOneWidget);
      // Kepala halaman dan kolom cari tetap di tempatnya.
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byKey(const ValueKey('filter-query')), findsOneWidget);
      expect(find.text('Hapus semua filter'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Hapus pencarian'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus pencarian'));
      await tester.pumpAndSettle();
      expect(c.query.value, '');
      expect(find.text('Tidak ada catatan yang cocok'), findsNothing);
      expect(find.text('Kopi'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );

      // 2. Jenis dan nominal membuat hasil kosong; semuanya terlepas sekaligus.
      c.applySortFilter(
        sort: c.sort.value,
        categoryIds: const {},
        minAmount: 900000000,
      );
      c.setFilter(TransactionTypeFilter.income);
      c.setQuery('zzz');
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);
      expect(c.activeFilterCount, 1);
      // Lencana jumlah saringan terlihat di tombol saring.
      expect(find.text('1'), findsWidgets);

      // Chip jenis di keadaan kosong bekerja: kembali ke Semua tak menolong
      // karena kata cari dan nominal masih aktif; reset yang membersihkan.
      await tester.ensureVisible(find.widgetWithText(DuneRingChip, 'Semua'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DuneRingChip, 'Semua'));
      await tester.pumpAndSettle();
      expect(c.filter.value, TransactionTypeFilter.all);
      expect(find.text('Tidak ada catatan yang cocok'), findsOneWidget);
      await tester.ensureVisible(find.text('Hapus semua filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus semua filter'));
      await tester.pumpAndSettle();
      expect(c.hasCriteria, isFalse);
      expect(c.minAmount.value, isNull);
      expect(find.text('Kopi'), findsOneWidget);
      expect(find.text('Hapus semua filter'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('baris chip hanya jenis; metode ada di lembar saring', (
    tester,
  ) async {
    await _open(tester, day: false);
    final c = Get.find<TransactionController>();
    c.paymentOptions.assignAll(const [PaymentChoice('m:cash', 'Tunai')]);
    await tester.pumpAndSettle();
    expect(find.byType(DuneRingChip), findsNWidgets(3));
    expect(find.widgetWithText(DuneRingChip, 'Tunai'), findsNothing);

    await tester.tap(find.byIcon(DuneIcons.filter));
    await tester.pumpAndSettle();
    final section = find.text('Metode pembayaran');
    await tester.scrollUntilVisible(
      section,
      150,
      scrollable: find.byType(Scrollable).last,
    );
    final cash = find.byKey(const ValueKey('filter-payment-m:cash'));
    await tester.ensureVisible(cash);
    await tester.pumpAndSettle();
    // Urutan bagian: Kategori, Metode pembayaran, Nominal.
    expect(
      tester.getTopLeft(section).dy,
      lessThan(tester.getTopLeft(find.text('Nominal')).dy),
    );
    await tester.tap(cash);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(c.paymentKey.value, 'm:cash');
    expect(c.activeFilterCount, 1);
    expect(find.text('1'), findsWidgets);

    // Chip jenis tidak lagi melepas metode.
    await tester.tap(find.widgetWithText(DuneRingChip, 'Pengeluaran'));
    await tester.pumpAndSettle();
    expect(c.paymentKey.value, 'm:cash');

    // Reset di lembar melepasnya.
    await tester.tap(find.byIcon(DuneIcons.filter));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(c.paymentKey.value, isNull);
    expect(c.activeFilterCount, 0);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(390, 844), const Size(360, 640)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('lembar daftar tidak menutupi total '
          '(${size.height.round()}, teks $scale)', (tester) async {
        await _open(tester, day: false, scale: scale, size: size);
        final income = tester.getRect(find.textContaining('Masuk'));
        final search = tester.getRect(find.byType(TextField));
        // Tepi lembar 212 (184 di layar pendek); isi mulai 18 di bawahnya.
        final panelTop = size.height < 700 ? 184.0 : 212.0;
        expect(income.bottom, lessThanOrEqualTo(panelTop + 1));
        expect(search.top, greaterThan(panelTop));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('chip filter aktif melepas satu kriteria', (tester) async {
    await _open(tester, day: false);
    final c = Get.find<TransactionController>();
    await tester.enterText(find.byType(TextField), 'zzz');
    c.setFilter(TransactionTypeFilter.income);
    c.applySortFilter(
      sort: c.sort.value,
      categoryIds: {1, 3},
      minAmount: 1000,
      paymentKey: 'm:cash',
    );
    await tester.pumpAndSettle();
    for (final key in [
      'query',
      'type',
      'category-1',
      'category-3',
      'payment',
      'amount',
    ]) {
      final chip = find.byKey(ValueKey('filter-$key'));
      expect(chip, findsOneWidget, reason: key);
    }
    Future<void> remove(String key) async {
      final chip = find.byKey(ValueKey('filter-$key'));
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(chip, findsNothing, reason: key);
    }

    await remove('category-1');
    expect(c.categoryIds, {3});
    await remove('payment');
    expect(c.paymentKey.value, isNull);
    await remove('amount');
    expect(c.minAmount.value, isNull);
    await remove('type');
    expect(c.filter.value, TransactionTypeFilter.all);
    await remove('query');
    expect(c.query.value, '');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('resetCriteria menghapus semua kriteria dan memuat sekali', (
    tester,
  ) async {
    await _open(tester, day: false);
    final c = Get.find<TransactionController>();
    c.setQuery('kopi');
    c.setFilter(TransactionTypeFilter.expense);
    c.setPayment('m:cash');
    c.applySortFilter(
      sort: TransactionSort.nominalTerbesar,
      categoryIds: {1},
      minAmount: 1,
      maxAmount: 2,
    );
    expect(c.hasCriteria, isTrue);
    c.resetCriteria();
    expect(c.query.value, '');
    expect(c.filter.value, TransactionTypeFilter.all);
    expect(c.paymentKey.value, isNull);
    expect(c.categoryIds, isEmpty);
    expect(c.minAmount.value, isNull);
    expect(c.maxAmount.value, isNull);
    expect(c.filterRange.value, isNull);
    expect(c.hasCriteria, isFalse);
    expect(c.sort.value, TransactionSort.terbaru);
    await tester.pumpAndSettle();
  });

  testWidgets('keadaan kosong menawarkan tambah transaksi', (tester) async {
    await _open(tester, day: true, items: []);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
    expect(find.text('Tambah transaksi'), findsOneWidget);
  });

  testWidgets('ikon cari muncul setelah tergulir, melebar jadi kolom, lalu '
      'mengecil lagi', (tester) async {
    final many = [
      for (var i = 1; i <= 24; i++)
        _tx(i, TransactionType.expense, 'Belanja $i', 10000 + i, 1, _noon),
    ];
    await _open(tester, day: false, items: many);
    // Di atas, kolom cari ada di daftar; ikon melayang belum tampil.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(DuneIcons.cari), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    // Kolom di daftar sudah tergulir pergi; ikon cari ada di bilah atas.
    final floating = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == 'Cari',
    );
    expect(floating, findsOneWidget);

    await tester.tap(floating);
    await tester.pumpAndSettle();
    final field = find.byType(TextField).last;
    await tester.enterText(field, 'belanja 7');
    await tester.pumpAndSettle();
    expect(Get.find<TransactionController>().query.value, 'belanja 7');

    // Dihapus lalu kehilangan fokus: kolom mengecil lagi menjadi ikon.
    await tester.enterText(field, '');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Cari',
      ),
      findsOneWidget,
    );
    // Tinggal kolom di daftar; kolom melayang sudah menciut jadi ikon.
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('judul besar menyusut mengikuti gulir, tidak melompat', (
    tester,
  ) async {
    final many = [
      for (var i = 1; i <= 24; i++)
        _tx(i, TransactionType.expense, 'Belanja $i', 10000 + i, 1, _noon),
    ];
    await _open(tester, day: false, items: many);
    final title = find.byType(RollingText);
    Offset topLeft() => tester.getTopLeft(title);
    double width() =>
        tester.getBottomRight(title).dx - tester.getTopLeft(title).dx;
    final w0 = width();
    final y0 = topLeft().dy;

    final list = find.byType(ListView);
    await tester.drag(list, const Offset(0, -35));
    await tester.pump();
    final wHalf = width();
    final yHalf = topLeft().dy;
    expect(wHalf, lessThan(w0));
    expect(wHalf, greaterThan(w0 * 0.84));
    expect(yHalf, lessThan(y0));
    expect(yHalf, greaterThan(y0 - 13));

    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(width(), closeTo(w0 * 0.84, w0 * 0.01));
    expect(topLeft().dy, lessThan(y0 - 5));
  });

  /// Geser baris [title] ke kanan (Ubah), lalu ketuk Duplikat di lembarnya.
  Future<void> duplicateFromSheet(WidgetTester tester, String title) async {
    await tester.drag(find.text(title).last, const Offset(150, 0));
    await tester.pumpAndSettle();
    final button = find.text('Duplikat transaksi ini');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    // Bukan pumpAndSettle: kabarnya habis sendiri sesudah lima detik.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<_Transactions> openWithForm(WidgetTester tester) async {
    final repository = await _open(tester, day: false);
    Get.put(
      TransactionFormController(
        repository,
        _Categories(),
        ocr: ReceiptOcrService(_NoText()),
      ),
    );
    return repository;
  }

  testWidgets('duplikat muncul di daftar; Urungkan menghapus salinannya', (
    tester,
  ) async {
    final repository = await openWithForm(tester);
    await duplicateFromSheet(tester, 'Kopi');
    expect(repository.items, hasLength(4));
    expect(find.text('Diduplikat ke hari ini'), findsOneWidget);
    expect(find.text('Kopi'), findsNWidgets(2));
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(repository.items, hasLength(3));
    expect(repository.deleted, [4]);
    expect(find.text('Kopi'), findsOneWidget);
  });

  testWidgets('salinan di luar periode: ditawari Lihat', (tester) async {
    final repository = await openWithForm(tester);
    final c = Get.find<TransactionController>();
    final yesterday = _noon.subtract(const Duration(days: 1));
    await c.setPeriod(DateRange(start: yesterday, end: yesterday));
    await tester.pumpAndSettle();
    await duplicateFromSheet(tester, 'Gaji');
    expect(repository.items, hasLength(4));
    expect(
      find.text('Diduplikat ke hari ini, di luar saringan ini'),
      findsOneWidget,
    );
    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();
    expect(c.preset, DateRangePreset.currentMonth);
    expect(c.range.value!.contains(DateTime.now()), isTrue);
    expect(c.isShown(repository.items.last), isTrue);
  });

  testWidgets('kolom cari melayang: latar pekat, judul memudar habis', (
    tester,
  ) async {
    await _open(
      tester,
      day: false,
      items: [
        for (var i = 1; i <= 20; i++)
          _tx(i, TransactionType.expense, 'Catatan $i', 1000, 1, _noon),
      ],
    );
    double title() => tester
        .widget<Opacity>(find.byKey(const ValueKey('transaksi-judul')))
        .opacity;
    expect(title(), 1);
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byTooltip('Cari').evaluate().isEmpty
          ? find.byIcon(DuneIcons.cari).last
          : find.byTooltip('Cari'),
    );
    await tester.pumpAndSettle();
    expect(title(), 0);
    final pill = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(const ValueKey('kolom-cari-melayang')),
            matching: find.byType(Container),
          )
          .first,
    );
    final gradient = (pill.decoration! as BoxDecoration).gradient!;
    expect(gradient.colors.every((color) => color.a == 1), isTrue);
    await tester.tap(find.byIcon(DuneIcons.tutup));
    await tester.pumpAndSettle();
    expect(title(), 1);
    expect(tester.takeException(), isNull);
  });
}

class _NoText implements ReceiptTextRecognizer {
  @override
  Future<String> recognize(String imagePath) async => '';

  @override
  Future<void> dispose() async {}
}
