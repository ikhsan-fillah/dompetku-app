import 'dart:io';
import 'dart:ui' as ui;

import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_colors.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/report/controllers/report_controller.dart';
import 'package:dompetku_app/features/report/views/report_page.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.now();

TransactionModel _tx(
  TransactionType type,
  int amount,
  int day, {
  int month = 0,
  int category = 1,
  PaymentMethod? method,
  String? provider,
  String? merchant,
}) {
  final date = DateTime(_now.year, _now.month + month, day);
  return TransactionModel(
    id: null,
    type: type,
    title: merchant ?? 'Catatan ${amount}',
    amount: amount,
    transactionDate: date,
    categoryId: category,
    merchantOrSource: merchant,
    paymentMethod: method,
    paymentProvider: provider,
    createdAt: date,
    updatedAt: date,
  );
}

List<TransactionModel> _data() {
  const e = TransactionType.expense;
  final list = <TransactionModel>[
    _tx(TransactionType.income, 5000000, 1, category: 5),
    _tx(TransactionType.income, 4500000, 2, month: -1, category: 5),
    _tx(e, 1795000, 1, month: -1, category: 1),
    for (var i = 0; i < 8; i++)
      _tx(
        e,
        46800,
        1 + (i * 2) % 18,
        method: PaymentMethod.eWallet,
        provider: 'gopay',
        merchant: 'Indomaret Kukusan',
      ),
    _tx(
      e,
      47100,
      12,
      method: PaymentMethod.eWallet,
      provider: 'gopay',
      merchant: 'Indomaret Kukusan',
    ),
    _tx(e, 162000, 4, method: PaymentMethod.cash),
    _tx(e, 40000, 9, method: PaymentMethod.eWallet, provider: 'ovo'),
    _tx(e, 103300, 12, method: PaymentMethod.eWallet, provider: 'shopeepay'),
    _tx(
      e,
      82700,
      7,
      category: 2,
      method: PaymentMethod.eWallet,
      provider: 'shopeepay',
    ),
    _tx(e, 343900, 12, category: 2, method: PaymentMethod.qris),
    _tx(e, 22100, 15, category: 3, method: PaymentMethod.qris),
    _tx(e, 246500, 12, category: 3, method: PaymentMethod.bankTransfer),
    _tx(
      e,
      94500,
      16,
      category: 4,
      method: PaymentMethod.eWallet,
      provider: 'dana',
    ),
    _tx(e, 63500, 6, category: 4, method: PaymentMethod.bankTransfer),
  ];
  return list;
}

class _Transactions implements TransactionRepository {
  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => _data()
      .where(
        (t) =>
            range == null ||
            (!t.transactionDate.isBefore(range.start) &&
                !t.transactionDate.isAfter(
                  DateTime(range.end.year, range.end.month, range.end.day, 23, 59),
                )),
      )
      .toList();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CategoryModel _cat(int id, String name, String icon, Color color, TransactionType type) =>
    CategoryModel(
      id: id,
      name: name,
      type: type,
      iconKey: icon,
      colorValue: color.toARGB32(),
      isDefault: false,
      isFavorite: false,
      sortOrder: id,
      isArchived: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _cat(1, 'Makanan', 'restaurant', AppColors.catFood, TransactionType.expense),
    _cat(2, 'Transportasi', 'directions_car', AppColors.catTransport, TransactionType.expense),
    _cat(3, 'Belanja', 'shopping_bag', AppColors.catShopping, TransactionType.expense),
    _cat(4, 'Tagihan', 'receipt_long', AppColors.catBills, TransactionType.expense),
    _cat(5, 'Gaji', 'payments', AppColors.incomeSalary, TransactionType.income),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

  Future<void> shot(WidgetTester tester, String name) async {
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

  Future<void> open(WidgetTester tester, Appearance appearance) async {
    await loadFonts();
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    Get.put(
      ReportController(
        _Transactions(),
        _Categories(),
        const FinancialCalculationService(),
      ),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              disableAnimations: true,
              padding: const EdgeInsets.only(top: 44),
              viewPadding: const EdgeInsets.only(top: 44),
            ),
            child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
          );
        },
        home: const ReportPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String tag(Appearance a) => a == Appearance.duneDay ? 'siang' : 'malam';

  Future<void> scrollTo(WidgetTester tester, double y) async {
    final state = tester.state<ScrollableState>(find.byType(Scrollable).first);
    state.position.jumpTo(y);
    await tester.pumpAndSettle();
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L24 ${appearance.name}', (tester) async {
      await open(tester, appearance);
      await shot(tester, 'L24-${tag(appearance)}');
      await scrollTo(tester, 551.5);
      await shot(tester, 'L24g2-${tag(appearance)}');
      await scrollTo(tester, 1102);
      await shot(tester, 'L24g3-${tag(appearance)}');
      await scrollTo(tester, 1600);
      await shot(tester, 'L24g4-${tag(appearance)}');
    });
  }
}
