import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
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

final _now = DateTime.utc(2026);

class _Drafts implements DraftRepository {
  _Drafts(this.items);

  final List<DraftModel> items;
  final statusLog = <String>[];

  @override
  Future<List<DraftModel>> getPending() async => List.of(items);

  @override
  Future<void> update(DraftModel draft) async {}

  @override
  Future<void> setStatus(int id, DraftStatus status) async {
    statusLog.add('$id:${status.name}');
    if (status != DraftStatus.pending) {
      items.removeWhere((d) => d.id == id);
    }
  }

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

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    CategoryModel(
      id: 7,
      name: 'Transport',
      type: TransactionType.expense,
      iconKey: 'car',
      colorValue: 0xFF3B6EA8,
      isDefault: false,
      isFavorite: false,
      sortOrder: 0,
      isArchived: false,
      createdAt: _now,
      updatedAt: _now,
    ),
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

Future<({_Tx tx, _Drafts drafts})> _open(
  WidgetTester tester,
  List<DraftModel> items,
) async {
  final tx = _Tx();
  final drafts = _Drafts(items);
  Get.put(DraftController(drafts, tx, categories: _Categories()));
  await tester.pumpWidget(
    GetMaterialApp(theme: AppTheme.light, home: const DraftsPage()),
  );
  await tester.runAsync(pumpEventQueue);
  await tester.pumpAndSettle();
  return (tx: tx, drafts: drafts);
}

/// Menunggu animasi terbang dan muat ulang, tanpa menunggu toast hilang.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  tearDown(Get.reset);

  group('keputusan geser', () {
    test('ambang 90 px menentukan konfirmasi, abaikan, atau batal', () {
      expect(draftSwipeDecision(120), DraftSwipe.confirm);
      expect(draftSwipeDecision(90), DraftSwipe.confirm);
      expect(draftSwipeDecision(89), DraftSwipe.none);
      expect(draftSwipeDecision(-89), DraftSwipe.none);
      expect(draftSwipeDecision(-90), DraftSwipe.dismiss);
      expect(draftSwipeDecision(0), DraftSwipe.none);
    });

    test('rotasi dx/16 derajat dan kekuatan cap dijepit 0..1', () {
      expect(draftSwipeRotation(16), closeTo(0.01745, 1e-4));
      expect(draftSwipeRotation(-32), closeTo(-0.0349, 1e-4));
      expect(draftSwipeProgress(45), closeTo(0.5, 1e-9));
      expect(draftSwipeProgress(-500), 1);
    });
  });

  group('tumpukan draf', () {
    testWidgets('menampilkan satu kartu penuh dan penghitung', (tester) async {
      await _open(tester, [_draft(1, categoryId: 7), _draft(2, categoryId: 7)]);
      expect(find.text('Ojek 1'), findsOneWidget);
      expect(find.text('Ojek 2'), findsNothing);
      expect(find.text('Draf 1 dari 2'), findsOneWidget);
      expect(find.text('Konfirmasi'), findsOneWidget);
    });

    testWidgets('ketuk penghitung membawa draf berikutnya ke depan', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, [_draft(1, categoryId: 7), _draft(2, categoryId: 7)]);
      expect(
        tester.getSemantics(find.text('Draf 1 dari 2')).label,
        'Draf berikutnya',
      );
      await tester.tap(find.text('Draf 1 dari 2'));
      await tester.pumpAndSettle();
      expect(find.text('Ojek 2'), findsOneWidget);
      expect(find.text('Draf 2 dari 2'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('geser kanan melewati ambang mengonfirmasi draf', (
      tester,
    ) async {
      final r = await _open(tester, [
        _draft(1, categoryId: 7),
        _draft(2, categoryId: 7),
      ]);
      await tester.drag(find.text('Ojek 1'), const Offset(200, 0));
      await _settle(tester);
      expect(r.tx.inserted, hasLength(1));
      expect(r.drafts.statusLog, ['1:confirmed']);
      expect(find.text('Ojek 2'), findsOneWidget);
    });

    testWidgets('geser kiri melewati ambang mengabaikan, Urungkan memulihkan', (
      tester,
    ) async {
      final r = await _open(tester, [
        _draft(1, categoryId: 7),
        _draft(2, categoryId: 7),
      ]);
      await tester.drag(find.text('Ojek 1'), const Offset(-200, 0));
      await _settle(tester);
      expect(r.drafts.statusLog, ['1:dismissed']);
      expect(r.tx.inserted, isEmpty);
      expect(find.text('Draf diabaikan'), findsOneWidget);
      expect(find.text('Urungkan'), findsOneWidget);
      await tester.tap(find.text('Urungkan'));
      await _settle(tester);
      expect(r.drafts.statusLog.last, '1:pending');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('geser di bawah ambang kembali tanpa aksi', (tester) async {
      final r = await _open(tester, [_draft(1, categoryId: 7)]);
      await tester.drag(find.text('Ojek 1'), const Offset(60, 0));
      await _settle(tester);
      expect(r.tx.inserted, isEmpty);
      expect(r.drafts.statusLog, isEmpty);
      expect(find.text('Ojek 1'), findsOneWidget);
    });

    testWidgets('tanpa kategori: geser kanan meminta kategori dulu', (
      tester,
    ) async {
      final r = await _open(tester, [_draft(1)]);
      await tester.drag(find.text('Ojek 1'), const Offset(200, 0));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      expect(find.text('Pilih kategori'), findsOneWidget);
      expect(r.tx.inserted, isEmpty);
      await tester.tap(find.byKey(const ValueKey('category-choice-7')));
      await _settle(tester);
      expect(r.tx.inserted.single.categoryId, 7);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('tanpa kategori: batal memilih mengembalikan kartu', (
      tester,
    ) async {
      final r = await _open(tester, [_draft(1)]);
      await tester.drag(find.text('Ojek 1'), const Offset(200, 0));
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10)); // tutup lembar
      await _settle(tester);
      expect(r.tx.inserted, isEmpty);
      expect(find.text('Ojek 1'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Ojek 1')).dx,
        lessThan(200),
        reason: 'kartu kembali ke tempat semula',
      );
    });

    testWidgets('tombol Abaikan juga menawarkan Urungkan', (tester) async {
      final r = await _open(tester, [_draft(1, categoryId: 7)]);
      await tester.tap(find.text('Abaikan'));
      await _settle(tester);
      expect(r.drafts.statusLog, ['1:dismissed']);
      expect(find.text('Urungkan'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });
}
