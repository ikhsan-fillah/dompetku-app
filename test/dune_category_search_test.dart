import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/category/controllers/category_controller.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/pages/category_manage_page.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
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
  _Categories();

  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _category(1, 'Makan', isDefault: true, favorite: true),
    _category(2, 'Kopi'),
    _category(4, 'Kopi susu'),
    _category(3, 'Lainnya', fallback: true),
  ];

  @override
  Future<Map<int, int>> transactionCounts() async {
    return {1: 12, 2: 1};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  Future<void> pumpPage(
    WidgetTester tester,
    Appearance appearance,
    double scale,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    Get.put(CategoryController(_Categories()));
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
        home: const CategoryManagePage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'Kategori cari $appearance @ $scale: melebar, menyaring, menutup',
        (tester) async {
          await pumpPage(tester, appearance, scale);
          // Awalnya chip jenis dan lambang cari; belum ada kolom teks.
          expect(find.byType(TextField), findsNothing);
          expect(find.text('Pengeluaran'), findsOneWidget);
          expect(find.byKey(const Key('category-sub-2')), findsOneWidget);

          await tester.tap(find.bySemanticsLabel('Cari'));
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.enterText(find.byType(TextField), 'kopi');
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('category-sub-2')), findsOneWidget);
          expect(find.byKey(const Key('category-sub-4')), findsOneWidget);
          expect(find.byKey(const Key('category-sub-1')), findsNothing);
          // Selagi tersaring baris tidak bisa diseret.
          expect(
            find.byType(ReorderableDelayedDragStartListener),
            findsNothing,
          );

          await tester.enterText(find.byType(TextField), 'zzz');
          await tester.pumpAndSettle();
          expect(find.text('Tidak ada kategori yang cocok.'), findsOneWidget);

          await tester.tap(find.byIcon(DuneIcons.tutup));
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsNothing);
          expect(find.byKey(const Key('category-sub-1')), findsOneWidget);
          expect(
            find.byType(ReorderableDelayedDragStartListener),
            findsWidgets,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Kategori cari: klasik tidak berubah', (tester) async {
    await pumpPage(tester, Appearance.classic, 1);
    expect(find.bySemanticsLabel('Cari'), findsNothing);
  });
}
