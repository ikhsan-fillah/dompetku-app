import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/features/calendar/controllers/calendar_controller.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/calendar/pages/calendar_page.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/dune_asset.dart';

import 'calendar_controller_test.dart'
    show FakeNoSpend, FakeTransactions, expense;

void main() {
  tearDown(Get.reset);

  late FakeNoSpend noSpend;
  final now = DateTime(2026, 12, 23, 10);

  Future<void> open(
    WidgetTester tester, {
    Appearance appearance = Appearance.classic,
    double textScale = 1,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    noSpend = FakeNoSpend();
    Get.put(
      CalendarController(
        FakeTransactions([
          expense(DateTime(2026, 12, 18), 20000),
          expense(DateTime(2026, 12, 20), 30000),
          expense(DateTime(2026, 12, 21), 30000),
          expense(DateTime(2026, 12, 22), 30000),
          expense(DateTime(2026, 12, 23), 10000, title: 'Kopi'),
          expense(DateTime(2026, 12, 23), 90000, title: 'Sepatu'),
        ]),
        noSpend,
        clock: () => now,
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
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const CalendarPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> toTop(WidgetTester tester) async {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
    await tester.pumpAndSettle();
  }

  Future<void> flow(WidgetTester tester, {bool dune = false}) async {
    // Dune menulis bulan saja di judul; klasik memakai bulan dan tahun.
    final month = (String name) => dune ? name : '$name 2026';
    expect(find.text(month('Desember')), findsOneWidget);
    expect(find.text('Runtun 4 hari'), findsOneWidget);
    // Hari ini terpilih: dua transaksi, yang terbesar disebut.
    if (dune) {
      expect(find.text('Rabu, 23 Des'), findsOneWidget);
      expect(find.text('−Rp 100.000'), findsOneWidget);
      expect(
        find.textContaining('Terbesar: Sepatu Rp 90.000'),
        findsOneWidget,
      );
      // Hari boros ditandai bulan purnama dan disebut di rincian.
      expect(find.textContaining('Bulan purnama'), findsOneWidget);
    } else {
      expect(find.text('23 Des 2026'), findsOneWidget);
      expect(find.text('Pengeluaran Rp 100.000'), findsOneWidget);
      expect(find.text('Terbesar: Sepatu (Rp 90.000)'), findsOneWidget);
      expect(find.textContaining('Hari boros'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);

    // Hari kosong bisa ditandai, lalu diurungkan.
    await tapKey(tester, 'calendar-day-19');
    expect(find.textContaining('Belum ada catatan'), findsWidgets);
    await tapKey(tester, 'calendar-patch');
    expect(find.textContaining('Ditandai tidak belanja'), findsWidgets);
    await toTop(tester);
    expect(find.text('Runtun 6 hari'), findsOneWidget);
    expect(noSpend.days, {DateTime(2026, 12, 19)});
    await tapKey(tester, 'calendar-unpatch');
    expect(noSpend.days, isEmpty);
    await toTop(tester);
    expect(find.text('Runtun 4 hari'), findsOneWidget);

    // Hari depan tidak bisa ditandai.
    await toTop(tester);
    await tapKey(tester, 'calendar-day-27');
    expect(find.textContaining('Belum tiba'), findsWidgets);
    expect(find.byKey(const Key('calendar-patch')), findsNothing);

    // Bulan berjalan tidak bisa dilewati; mundur ke November.
    await toTop(tester);
    await tapKey(tester, 'calendar-next');
    expect(find.text(month('Desember')), findsOneWidget);
    await tapKey(tester, 'calendar-prev');
    expect(find.text(month('November')), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  testWidgets('klasik: kalender, tandai hari kosong, pindah bulan', (
    tester,
  ) async {
    await open(tester);
    await flow(tester);
  });

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        '${appearance.name} teks ${(scale * 100).round()}%: kalender dan tandai hari',
        (tester) async {
          await open(tester, appearance: appearance, textScale: scale);
          expect(find.byType(DunePage), findsOneWidget);
          expect(
            findDuneAsset(
              appearance == Appearance.duneDay ? 'gurun-siang' : 'gurun-malam',
            ),
            findsOneWidget,
          );
          expect(findDuneAsset('moon-krelln'), findsOneWidget);
          expect(findDuneAsset('moon-muaddib'), findsOneWidget);
          await flow(tester, dune: true);
        },
      );
    }
  }

  testWidgets('label pembaca layar sebuah hari menyebut tanggal dan isinya', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester, appearance: Appearance.duneNight);
    expect(
      find.bySemanticsLabel(RegExp('^23 Desember, Pengeluaran Rp 100.000')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('^19 Desember, Belum ada catatan')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('^27 Desember, Belum tiba')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('gagal memuat: pesan dan Coba lagi', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(Appearance.duneNight);
    Get.put(service);
    Get.put(CalendarController(_Broken(), FakeNoSpend(), clock: () => now));
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const CalendarPage()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat kalender.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}

class _Broken extends FakeTransactions {
  _Broken() : super(const []);

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) =>
      throw StateError('rusak');
}
