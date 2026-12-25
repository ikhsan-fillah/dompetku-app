import 'dart:io';
import 'dart:ui' as ui;

import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/theme/app_colors.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/budget/services/daily_allowance_service.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/profile/controllers/profile_controller.dart';
import 'package:dompetku_app/features/profile/services/profile_cover_service.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kerangka bersama tes render kelompok Transaksi.
class FakeTransactions implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #count => Future<int>.value(128),
        #firstTransactionDate => Future<DateTime?>.value(DateTime(2026, 5, 14)),
        _ => throw UnimplementedError('${invocation.memberName}'),
      };
}

class FakeTransactionController extends TransactionController {
  FakeTransactionController() : super(FakeTransactions());

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> load({DateRange? selectedRange, bool silent = false}) async {}
}

DateTime _at(int daysAgo, int h, int m) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day - daysAgo, h, m);
}

TransactionModel tx(
  int id,
  String title,
  int amount,
  int category,
  DateTime at, {
  bool income = false,
  PaymentMethod method = PaymentMethod.eWallet,
  String? provider,
}) => TransactionModel(
  id: id,
  type: income ? TransactionType.income : TransactionType.expense,
  title: title,
  amount: amount,
  transactionDate: at,
  categoryId: category,
  paymentMethod: method,
  paymentProvider: provider,
  createdAt: at,
  updatedAt: at,
);

CategoryModel cat(int id, String name, String icon, Color color,
        {bool income = false}) =>
    CategoryModel(
      id: id,
      name: name,
      type: income ? TransactionType.income : TransactionType.expense,
      iconKey: icon,
      colorValue: color.toARGB32(),
      isDefault: false,
      isFavorite: false,
      sortOrder: id,
      isArchived: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

List<CategoryModel> sampleCategories() => [
  cat(1, 'Makanan', 'restaurant', AppColors.catFood),
  cat(2, 'Transportasi', 'directions_car', AppColors.catTransport),
  cat(3, 'Belanja', 'shopping_bag', AppColors.catShopping),
  cat(4, 'Tagihan', 'receipt_long', AppColors.catBills),
  cat(5, 'Gaji', 'payments', AppColors.catShopping, income: true),
];

List<TransactionModel> sampleTransactions() => [
  tx(1, 'Nasi goreng Pak Kumis', 28000, 1, _at(0, 12, 40), provider: 'gopay'),
  tx(2, 'Gojek ke kampus', 18500, 2, _at(0, 7, 15), provider: 'gopay'),
  tx(3, 'Indomaret Kukusan', 64200, 3, _at(1, 19, 42),
      method: PaymentMethod.cash),
  tx(4, 'Kopi Kenangan', 22000, 1, _at(1, 15, 10), provider: 'ovo'),
  tx(5, 'Gaji asisten lab', 1500000, 5, _at(7, 9, 0),
      income: true, method: PaymentMethod.bankTransfer, provider: 'bca'),
  tx(6, 'Token listrik', 102000, 4, _at(7, 20, 5),
      method: PaymentMethod.bankTransfer, provider: 'bca'),
];

class RenderKit {
  RenderKit(this.tester);

  final WidgetTester tester;

  static const _fonts = {
    'DuneManrope': [
      'assets/fonts/dune_manrope_500.ttf',
      'assets/fonts/dune_manrope_600.ttf',
      'assets/fonts/dune_manrope_700.ttf',
      'assets/fonts/dune_manrope_800.ttf',
    ],
    'DuneDisplay': ['assets/fonts/dune_display.ttf'],
    'DuneIkon': ['assets/fonts/DuneIkon.ttf'],
    'DuneSerif': ['assets/fonts/dune_serif_italic.ttf'],
  };

  Future<void> loadFonts() async {
    for (final f in _fonts.entries) {
      final loader = FontLoader(f.key);
      for (final path in f.value) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  }

  /// Pengendali dasar: tampilan, kulit, profil, dan Transaksi berisi contoh.
  Future<FakeTransactionController> setUp(
    Appearance appearance, {
    bool allowance = true,
    List<TransactionModel>? data,
  }) async {
    Get.reset();
    SharedPreferences.setMockInitialValues({'displayName': 'Ikzy'});
    final prefs = SharedPrefsService();
    await Get.put(AppearanceService(prefs)).select(appearance);
    Get.put(ProfileCoverService(prefs));
    Get.put(
      ProfileController(
        prefs,
        transactions: FakeTransactions(),
        themeApplier: (_) {},
      ),
    );
    Get.put(MainShellController());
    final c = Get.put<TransactionController>(FakeTransactionController())
        as FakeTransactionController;
    c.categories.assignAll(sampleCategories());
    final items = data ?? sampleTransactions();
    c.state.value = items.isEmpty
        ? const ResourceState.empty()
        : ResourceState.success(items);
    c.range.value = DateRange.fromPreset(DateRangePreset.currentMonth);
    c.summary.value = const TransactionSummary(income: 5000000, expense: 1580000);
    c.noteCount.value = 42;
    for (final item in items) {
      final option = PaymentChoice.of(item);
      if (option != null && !c.paymentOptions.any((o) => o.key == option.key)) {
        c.paymentOptions.add(option);
      }
    }
    if (allowance) {
      c.allowance.value = const DailyAllowance(perDay: 39000, leftToday: 39000);
    }
    return c;
  }

  Future<void> show(Widget home, {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            // Bilah status 44 piksel, seperti bingkai kanvas.
            padding: const EdgeInsets.only(top: 44),
            viewPadding: const EdgeInsets.only(top: 44),
          ),
          child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
        ),
        home: home,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> shot(String name) async {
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
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!);
  }

  static String suffix(Appearance a) =>
      a == Appearance.duneDay ? 'siang' : 'malam';
}
