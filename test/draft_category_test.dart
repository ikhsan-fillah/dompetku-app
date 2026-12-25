import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/drafts/controllers/draft_controller.dart';
import 'package:dompetku_app/features/drafts/models/draft_model.dart';
import 'package:dompetku_app/features/drafts/pages/drafts_page.dart';
import 'package:dompetku_app/features/drafts/repositories/draft_repository.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.utc(2026);

class _Drafts implements DraftRepository {
  _Drafts(this.items);

  List<DraftModel> items;
  final updated = <DraftModel>[];

  @override
  Future<List<DraftModel>> getPending() async => List.of(items);

  @override
  Future<void> update(DraftModel draft) async {
    updated.add(draft);
    items = [for (final d in items) d.id == draft.id ? draft : d];
  }

  @override
  Future<void> setStatus(int id, DraftStatus status) async =>
      items.removeWhere((d) => d.id == id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tx implements TransactionRepository {
  final inserted = <TransactionModel>[];

  @override
  Future<int> insert(TransactionModel transaction) async {
    inserted.add(transaction);
    return inserted.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CategoryModel _cat(int id, String name) => CategoryModel(
  id: id,
  name: name,
  type: TransactionType.expense,
  iconKey: 'car',
  colorValue: 0xFF3B6EA8,
  isDefault: false,
  isFavorite: false,
  sortOrder: id,
  isArchived: false,
  createdAt: _now,
  updatedAt: _now,
);

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _cat(7, 'Transport'),
    _cat(8, 'Makanan'),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DraftModel _draft(int id, {int? categoryId}) => DraftModel(
  id: id,
  source: 'GoPay',
  kind: TransactionType.expense,
  amount: 25000,
  merchant: 'Ojek $id',
  categoryId: categoryId,
  detectedAt: DateTime(2026, 10, 3, 14, 5),
  dedupeKey: 'k$id',
);

void main() {
  tearDown(Get.reset);

  test('nama kategori dimuat dan ganti kategori tersimpan', () async {
    final repository = _Drafts([_draft(1)]);
    final controller = DraftController(
      repository,
      _Tx(),
      categories: _Categories(),
    );
    await controller.load();
    expect(controller.categoryOf(_draft(1, categoryId: 7))?.name, 'Transport');
    expect(controller.categoryOf(_draft(1)), isNull);

    expect(await controller.changeCategory(_draft(1), 8), isTrue);
    expect(repository.updated.single.categoryId, 8);
    expect(controller.state.value.data!.single.categoryId, 8);
  });

  Future<_Drafts> open(
    WidgetTester tester, {
    Appearance appearance = Appearance.classic,
    double textScale = 1,
    List<DraftModel>? drafts,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    final repository = _Drafts(drafts ?? [_draft(1, categoryId: 7)]);
    Get.put(DraftController(repository, _Tx(), categories: _Categories()));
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
        home: const DraftsPage(),
      ),
    );
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('klasik: kartu menampilkan kategori dan bisa diganti', (
    tester,
  ) async {
    final repository = await open(tester);
    expect(find.byKey(const Key('draft-category')), findsOneWidget);
    expect(find.text('Transport'), findsOneWidget);

    await tester.tap(find.byKey(const Key('draft-category')));
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
    expect(find.text('Pilih kategori'), findsOneWidget);
    await tester.tap(find.text('Makanan'));
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
    expect(repository.updated.single.categoryId, 8);
    expect(find.text('Makanan'), findsOneWidget);
  });

  testWidgets('draf tanpa kategori menampilkan ajakan memilih', (tester) async {
    await open(tester, drafts: [_draft(1)]);
    expect(find.text('Belum berkategori'), findsOneWidget);
  });

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        '${appearance.name} teks ${(scale * 100).round()}%: kartu, ganti kategori, aksi',
        (tester) async {
          final repository = await open(
            tester,
            appearance: appearance,
            textScale: scale,
            drafts: [_draft(1, categoryId: 7), _draft(2)],
          );
          expect(find.byType(DunePage), findsOneWidget);
          expect(find.text('Konfirmasi semua'), findsOneWidget);
          expect(find.text('Ojek 1'), findsOneWidget);
          expect(find.text('Transport'), findsOneWidget);
          // Tiga tombol bulat: buang, ubah, simpan.
          expect(find.byTooltip('Buang draf'), findsOneWidget);
          expect(find.byTooltip('Ubah draf'), findsOneWidget);
          expect(find.byTooltip('Simpan draf'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const Key('draft-category')));
          await tester.runAsync(pumpEventQueue);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Makanan'));
          await tester.runAsync(pumpEventQueue);
          await tester.pumpAndSettle();
          expect(repository.updated.single.categoryId, 8);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Dune: tanpa draf menampilkan keterangan kosong', (tester) async {
    await open(tester, appearance: Appearance.duneNight, drafts: const []);
    expect(find.text('Belum ada draf'), findsOneWidget);
  });
}
