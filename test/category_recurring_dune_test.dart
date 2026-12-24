import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/category/controllers/category_controller.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/pages/category_manage_page.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/recurring/controllers/recurring_controller.dart';
import 'package:dompetku_app/features/recurring/models/recurring_rule.dart';
import 'package:dompetku_app/features/recurring/pages/recurring_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

CategoryModel _category(
  int id,
  String name, {
  bool isDefault = false,
  bool favorite = false,
  bool fallback = false,
}) => CategoryModel(
  id: id,
  name: fallback ? CategoryModel.fallbackName : name,
  type: TransactionType.expense,
  iconKey: 'utensils',
  colorValue: 0xFF886644,
  isDefault: isDefault || fallback,
  isFavorite: favorite,
  sortOrder: id,
  isArchived: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _Categories implements CategoryRepository {
  _Categories({this.failCounts = false});
  final bool failCounts;

  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _category(1, 'Makan', isDefault: true, favorite: true),
    _category(2, 'Kopi'),
    _category(3, 'Lainnya', fallback: true),
  ];

  @override
  Future<Map<int, int>> transactionCounts() async {
    if (failCounts) throw StateError('db');
    return {1: 12, 2: 1};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Store implements RecurringStore {
  _Store(this.items);
  final List<RecurringRule> items;

  @override
  Future<List<RecurringRule>> getAll() async => items;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RecurringRule _rule(int id, String name, int day, int amount) => RecurringRule(
  id: id,
  name: name,
  type: RecurringType.expense,
  categoryId: 1,
  amount: amount,
  frequency: RecurringFrequency.monthly,
  dayOfMonth: day,
  startDate: DateTime(2026, 1, 1),
  mode: RecurringMode.ask,
  isActive: true,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  tearDown(Get.reset);

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page,
    Appearance appearance,
    double scale,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: page,
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final appearance in Appearance.values) {
    for (final scale in [1.0, 1.3]) {
      final tag = '$appearance @ $scale';

      testWidgets('Kategori $tag: jumlah transaksi per kategori', (
        tester,
      ) async {
        Get.put(CategoryController(_Categories()));
        await pumpPage(tester, const CategoryManagePage(), appearance, scale);
        String sub(int id) =>
            tester.widget<Text>(find.byKey(Key('category-sub-$id'))).data!;
        if (appearance == Appearance.classic) {
          expect(sub(1), 'Bawaan · 12 transaksi');
          expect(sub(2), 'Kustom · 1 transaksi');
          expect(sub(3), 'Bawaan · penampung, tidak bisa dihapus');
        } else {
          // Rancangan Dune: hanya jumlah, atau "Belum dipakai" bila nol.
          expect(sub(1), '12 transaksi');
          expect(sub(2), '1 transaksi');
          expect(sub(3), 'Belum dipakai');
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('Berulang $tag: kartu tagihan berikutnya', (tester) async {
        Get.put(
          RecurringController(
            _Store([
              _rule(1, 'Listrik', 25, 438000),
              _rule(2, 'Netflix', 30, 54000),
            ]),
            clock: () => DateTime(2026, 12, 24, 9),
          ),
        );
        await pumpPage(tester, const RecurringPage(), appearance, scale);
        if (appearance == Appearance.classic) {
          expect(find.byKey(const Key('next-bill')), findsOneWidget);
          expect(find.text('Tagihan berikutnya'), findsOneWidget);
          expect(
            tester.widget<Text>(find.byKey(const Key('next-bill-when'))).data,
            'Besok · 25 Des 2026',
          );
        } else {
          // Rancangan Dune: tagihan terdekat jadi baris pertama yang disorot,
          // dengan hitungan hari di barisnya sendiri.
          expect(find.text('Listrik'), findsOneWidget);
          expect(find.text('Besok'), findsOneWidget);
          expect(find.text('6 hari lagi'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Kategori tetap tampil bila jumlah gagal dimuat', (tester) async {
    Get.put(CategoryController(_Categories(failCounts: true)));
    await pumpPage(tester, const CategoryManagePage(), Appearance.duneNight, 1);
    expect(
      tester.widget<Text>(find.byKey(const Key('category-sub-1'))).data,
      'Bawaan',
    );
  });

  testWidgets('Berulang Dune: daftar kosong mengajak menambah', (tester) async {
    Get.put(RecurringController(_Store(const [])));
    await pumpPage(tester, const RecurringPage(), Appearance.duneDay, 1.3);
    expect(find.byKey(const Key('next-bill')), findsNothing);
    expect(find.text('Tambah transaksi berulang'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
