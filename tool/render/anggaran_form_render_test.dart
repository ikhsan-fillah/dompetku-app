import 'dart:io';
import 'dart:ui' as ui;

import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/budget/controllers/budget_form_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_form_controller.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/transaction/widgets/transaction_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime(2026, 12, 19, 12);

class _Transactions implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CategoryModel _cat(int id, String name, String icon, int color) =>
    CategoryModel(
      id: id,
      name: name,
      type: TransactionType.expense,
      iconKey: icon,
      colorValue: color,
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
    _cat(1, 'Makanan', 'restaurant', 0xFFE57373),
    _cat(2, 'Transportasi', 'directions_car', 0xFF64B5F6),
    _cat(3, 'Belanja', 'shopping_bag', 0xFFFFB74D),
    _cat(4, 'Tagihan', 'receipt_long', 0xFFBA68C8),
    _cat(5, 'Hiburan', 'movie', 0xFFF06292),
    _cat(6, 'Kesehatan', 'health_and_safety', 0xFF81C784),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async {
    final now = DateTime.now();
    return [
      BudgetModel(
        id: 5,
        name: 'Makan',
        amountLimit: 550000,
        categoryId: 1,
        startDate: DateTime(now.year, now.month - 1, 1),
        endDate: DateTime(now.year, now.month, 0),
        isArchived: false,
        createdAt: _now,
        updatedAt: _now,
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Ocr implements ReceiptTextRecognizer {
  @override
  Future<String> recognize(String imagePath) async => '';

  @override
  Future<void> dispose() async {}
}

void main() {
  tearDown(Get.reset);

  Future<void> loadFonts() async {
    for (final f in {
      'DuneManrope': [
        'assets/fonts/dune_manrope_500.ttf',
        'assets/fonts/dune_manrope_600.ttf',
        'assets/fonts/dune_manrope_700.ttf',
        'assets/fonts/dune_manrope_800.ttf',
      ],
      'DuneDisplay': ['assets/fonts/dune_display.ttf'],
      'DuneIkon': ['assets/fonts/DuneIkon.ttf'],
      'DuneSerif': ['assets/fonts/dune_serif_italic.ttf'],
      'packages/lucide_icons_flutter/Lucide': [
        'packages/lucide_icons_flutter/assets/lucide.ttf',
      ],
      'packages/lucide_icons_flutter/Lucide300': [
        'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf',
      ],
    }.entries) {
      final loader = FontLoader(f.key);
      for (final path in f.value) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render Buat anggaran ${appearance.name}', (tester) async {
      await loadFonts();
      SharedPreferences.setMockInitialValues({});
      final prefs = SharedPrefsService();
      await Get.put(AppearanceService(prefs)).select(appearance);
      Get.put(BudgetFormController(_Budgets(), _Categories()));
      Get.put(
        TransactionFormController(
          _Transactions(),
          _Categories(),
          ocr: ReceiptOcrService(_Ocr()),
        ),
      );
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showTransactionSheet(
                    context,
                    initialMode: FinancialInputMode.budget,
                  ),
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.enterText(
        find.byKey(const ValueKey('dune-amount-input')),
        '600000',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'Makanan Desember',
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')),
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      });
      final dir = Directory(Platform.environment['RENDER_OUT'] ?? '/tmp/render')
        ..createSync(recursive: true);
      File(
        '${dir.path}/L17-${appearance == Appearance.duneDay ? 'siang' : 'malam'}.png',
      ).writeAsBytesSync(bytes!);
    });
  }
}
