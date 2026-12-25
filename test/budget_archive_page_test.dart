import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dompetku_app/features/budget/controllers/budget_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/budget/views/budget_archive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

final _now = DateTime(2026, 9, 29, 12);

class _Budgets implements BudgetRepository {
  _Budgets(this.items);

  final List<BudgetModel> items;

  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async =>
      includeArchived
      ? List.of(items)
      : items.where((budget) => !budget.isArchived).toList();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

BudgetModel _budget(int id, {required bool archived, String name = 'Makan'}) =>
    BudgetModel(
      id: id,
      name: name,
      amountLimit: 1000000,
      categoryId: 1,
      startDate: DateTime(2026, 9, 1),
      endDate: DateTime(2026, 9, 30),
      isArchived: archived,
      createdAt: _now,
      updatedAt: _now,
    );

void main() {
  tearDown(Get.reset);

  Future<BudgetController> open(
    WidgetTester tester,
    List<BudgetModel> items,
  ) async {
    final controller = Get.put(BudgetController(_Budgets(items)));
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const BudgetArchivePage()),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets(
    'belum ada yang diarsipkan menampilkan keterangan, bukan loading',
    (tester) async {
      final controller = await open(tester, [_budget(1, archived: false)]);

      expect(controller.archived.value.status, ResourceStatus.empty);
      expect(find.text('Tidak ada anggaran terarsip'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets('hanya anggaran terarsip yang ditampilkan', (tester) async {
    await open(tester, [
      _budget(1, archived: false, name: 'Aktif'),
      _budget(2, archived: true, name: 'Lama'),
    ]);

    expect(find.textContaining('Lama'), findsWidgets);
    expect(find.textContaining('Aktif'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('tampilan ${appearance.name}: daftar, pulihkan dan hapus', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final service = AppearanceService(SharedPrefsService());
      await service.select(appearance);
      Get.put(service);
      final controller = Get.put(
        BudgetController(
          _Budgets([
            _budget(1, archived: false, name: 'Aktif'),
            _budget(2, archived: true, name: 'Lama'),
          ]),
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
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const BudgetArchivePage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DunePage), findsOneWidget);
      expect(find.text('Lama'), findsOneWidget);
      expect(find.text('Aktif'), findsNothing);
      bool labelled(String label) => find
          .byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == label,
          )
          .evaluate()
          .length ==
          1;
      expect(labelled('Pulihkan Lama'), isTrue);
      expect(labelled('Hapus Lama'), isTrue);
      expect(tester.takeException(), isNull);
      expect(controller.archived.value.status, ResourceStatus.success);
    });
  }
}
