import 'dart:io';

import 'package:dompetku_app/core/i18n/app_language.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/balance_privacy_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/utils/date_label.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/widgets/app_bottom_nav.dart';
import 'package:dompetku_app/core/widgets/dune/dune_nav_bar.dart';
import 'package:dompetku_app/core/widgets/dune/dune_sky.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/controllers/dashboard_controller.dart';
import 'package:dompetku_app/features/dashboard/models/dashboard_summary_model.dart';
import 'package:dompetku_app/features/dashboard/models/dashboard_view_models.dart';
import 'package:dompetku_app/features/dashboard/models/expense_slice.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/home/pages/dune_home_page.dart';
import 'package:dompetku_app/features/home/pages/home_page.dart';
import 'package:dompetku_app/features/home/widgets/dune_home_gate.dart';
import 'package:dompetku_app/features/profile/controllers/profile_controller.dart';
import 'package:dompetku_app/features/profile/pages/dune_cover_page.dart';
import 'package:dompetku_app/features/profile/pages/dune_profile_page.dart';
import 'package:dompetku_app/features/profile/services/profile_cover_service.dart';
import 'package:dompetku_app/features/profile/widgets/dune_cover.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:dompetku_app/features/shell/pages/main_shell_page.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_controller.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/transaction/services/transaction_list_service.dart';
import 'package:dompetku_app/core/widgets/dune/dune_wheel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/dune_asset.dart';

class _Transactions implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #count => Future<int>.value(128),
        #firstTransactionDate => Future<DateTime?>.value(DateTime(2026, 5, 14)),
        _ => throw UnimplementedError('${invocation.memberName}'),
      };
}

class _Categories implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Datanya diisi langsung oleh tes, tidak dari database.
class _Dashboard extends DashboardController {
  _Dashboard()
    : super(_Transactions(), FinancialCalculationService(), _Categories());

  var retries = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> refreshDashboard({bool silent = false}) async => retries++;
}

final _data = DashboardData(
  summary: const DashboardSummaryModel(
    income: 5000000,
    expense: 1580000,
    balance: 3420000,
  ),
  trend: const [],
  previousPeriodExpenseChange: 0,
  expenses: const [
    ExpenseSlice(
      categoryId: 1,
      name: 'Makanan & minuman',
      colorValue: 0xFFE57373,
      amount: 1280000,
      percent: 81,
    ),
    ExpenseSlice(
      categoryId: 2,
      name: 'Transportasi',
      colorValue: 0xFF64B5F6,
      amount: 300000,
      percent: 19,
    ),
  ],
  favorites: const [
    CategoryCardData(
      categoryId: 1,
      name: 'Makanan & minuman',
      iconKey: 'restaurant',
      colorValue: 0xFFE57373,
      amount: 1280000,
      sharePercent: 81,
    ),
  ],
  recent: [
    RecentTransactionItem(
      id: 1,
      title: 'Gaji asisten lab',
      categoryName: 'Gaji',
      iconKey: 'payments',
      colorValue: 0xFF43A047,
      amount: 1500000,
      isIncome: true,
      date: DateTime.now(),
    ),
  ],
  insight: const DashboardInsight(message: 'Belanja naik 18%.'),
);

void main() {
  late _Dashboard dashboard;
  late ProfileCoverService covers;

  Future<void> setUpApp(Appearance appearance) async {
    SharedPreferences.setMockInitialValues({'displayName': 'Ikzy'});
    final prefs = SharedPrefsService();
    await Get.put(AppearanceService(prefs)).select(appearance);
    covers = Get.put(ProfileCoverService(prefs));
    Get.put(
      ProfileController(
        prefs,
        transactions: _Transactions(),
        themeApplier: (_) {},
      ),
    );
    Get.put(MainShellController());
    dashboard = _Dashboard();
    Get.put<DashboardController>(dashboard);
    dashboard.hasAnyTransactions.value = true;
    dashboard.hasTransactionsInPeriod.value = true;
    dashboard.state.value = ResourceState.success(_data);
  }

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    double textScale = 1,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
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
        home: page,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  tearDown(Get.reset);

  testWidgets('tema klasik tetap memakai Beranda dan navigasi lama', (
    tester,
  ) async {
    await setUpApp(Appearance.classic);
    await show(tester, const MainShellPage());
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.byType(DuneNavBar), findsNothing);
    expect(find.byType(DuneSky), findsNothing);
  });

  testWidgets('tombol kembali: filter Transaksi dilepas dulu, baru pindah tab', (
    tester,
  ) async {
    await setUpApp(Appearance.duneNight);
    final shell = Get.find<MainShellController>();
    final transactions = Get.put(
      TransactionController(_Transactions(), categories: _Categories()),
    );
    shell.select(1);
    await show(tester, const MainShellPage());
    transactions.setFilter(TransactionTypeFilter.income);
    transactions.setQuery('martabak');
    await tester.pump(const Duration(milliseconds: 500));

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));
    expect(shell.tabIndex.value, 1);
    expect(transactions.hasCriteria, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));
    expect(shell.tabIndex.value, 0);
  });

  testWidgets('tema Dune: Beranda memakai data asli dan bisa ke Profil', (
    tester,
  ) async {
    await setUpApp(Appearance.duneNight);
    await show(tester, const MainShellPage());
    expect(find.byType(DuneHomePage), findsOneWidget);
    // Beranda memakai gurun yang sama dengan tab lain, tanpa lapisan langit.
    expect(find.byType(DuneSky), findsNothing);
    // Blur asli paling banyak dua per halaman (aturan W02).
    expect(find.byType(BackdropFilter).evaluate().length, lessThanOrEqualTo(2));
    expect(find.text('Halo, Ikzy'), findsOneWidget);
    expect(find.text('Rp 3.420.000'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('+Rp 1.500.000'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(DuneProfilePage), findsOneWidget);
    expect(find.byType(DuneHomePage), findsNothing);
    expect(find.text('Mencatat sejak Mei 2026'), findsOneWidget);
  });

  testWidgets('tab yang sudah dibuka tetap hidup dan pindah 200 ms', (
    tester,
  ) async {
    await setUpApp(Appearance.duneNight);
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const MainShellPage()),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final home = find.byType(DuneHomePage, skipOffstage: false);
    final state = tester.element(home);

    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Di tengah pergantian kedua tab masih tergambar.
    expect(find.byType(DuneHomePage), findsOneWidget);
    expect(find.byType(DuneProfilePage), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    expect(find.byType(DuneHomePage), findsNothing);
    expect(tester.element(home), same(state));

    final profile = tester.element(find.byType(DuneProfilePage));
    Get.find<MainShellController>().select(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    expect(tester.element(find.byType(DuneHomePage)), same(state));
    expect(
      tester.element(find.byType(DuneProfilePage, skipOffstage: false)),
      same(profile),
    );
  });

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets(
      'Beranda ${appearance.name} mengikuti acuan: kepala, saldo, pintasan',
      (tester) async {
        await setUpApp(appearance);
        await show(tester, const MainShellPage());
        final now = DateTime.now();
        // Kepala: hari dan tanggal, bukan rentang periode.
        expect(find.text(DateLabel.weekdayDate(now)), findsOneWidget);
        // Label saldo memuat nama bulan dan membuka pilihan periode.
        final month = DateLabel.monthOf(
          Get.find<DashboardController>().range.value,
        );
        expect(month, isNotNull);
        final label = find.byKey(const ValueKey('balance-period'));
        expect(label, findsOneWidget);
        expect(
          find.descendant(
            of: label,
            matching: find.text('Saldo ${AppLanguage.monthLong(month!)}'),
          ),
          findsOneWidget,
        );
        expect(find.text('Air tersimpan bulan ini'), findsOneWidget);
        // Tanggal dari dan sampai tampil di bawah label.
        expect(
          find.text(
            DateLabel.range(Get.find<DashboardController>().range.value),
          ),
          findsOneWidget,
        );
        // Empat pintasan, Kalender pindah ke kepala.
        for (final name in ['Laporan', 'Tabungan', 'Berulang', 'Rekap']) {
          expect(find.text(name), findsWidgets);
        }
        expect(find.text('Kalender'), findsNothing);
        expect(find.byTooltip('Kalender'), findsOneWidget);
        expect(find.text('Ke mana uangmu pergi'), findsOneWidget);
        expect(find.text('Detail'), findsOneWidget);
        // Gambar latar: gurun senja (Malam) atau siang (Siang) di letak prototipe.
        final art = findDuneAsset(
          appearance == Appearance.duneDay ? 'gurun-siang' : 'gurun-senja',
        );
        // Latar Beranda, dan gambar gerbang bila berkas pribadinya tidak ada.
        expect(art, findsWidgets);
        final rect = tester.getRect(art.first);
        expect(rect.left, closeTo(-40, 0.5));
        expect(rect.top, closeTo(-175, 0.5));
        expect(rect.width, closeTo(470, 0.5));
      },
    );
  }

  for (final appearance in [Appearance.classic, Appearance.duneNight]) {
    testWidgets('Beranda ${appearance.name}: ikon mata menyembunyikan saldo', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await setUpApp(appearance);
      Get.put(BalancePrivacyService(SharedPrefsService()));
      await show(tester, const MainShellPage());
      expect(find.textContaining('3.420.000'), findsOneWidget);

      await tester.tap(find.byTooltip('Sembunyikan saldo'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('3.420.000'), findsNothing);
      expect(find.text(BalancePrivacyService.mask), findsWidgets);
      expect(find.byTooltip('Tampilkan saldo'), findsOneWidget);

      await tester.tap(find.byTooltip('Tampilkan saldo'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('3.420.000'), findsOneWidget);
    });
  }

  testWidgets('Profil Dune: jam pengingat punya pilihan cepat dan roda jam', (
    tester,
  ) async {
    await setUpApp(Appearance.duneNight);
    Get.find<MainShellController>().select(3);
    await show(tester, const MainShellPage());
    await tester.ensureVisible(find.text('21.00').first);
    await tester.pump();
    await tester.tap(find.text('21.00').first);
    await tester.pumpAndSettle();
    expect(find.text('19.00'), findsOneWidget);
    expect(find.byKey(const Key('reminder-wheel')), findsOneWidget);

    // Pilihan cepat memutar roda ke 19.00; menggeser roda jam dua angka
    // menjadikannya 21.00, lalu roda menit satu angka menjadikannya 21.01.
    await tester.tap(find.text('19.00'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(DuneWheel).at(0), const Offset(0, -88));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(DuneWheel).at(1), const Offset(0, -44));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(
      Get.find<ProfileController>().dailyReminderMinutes.value,
      21 * 60 + 1,
    );
  });

  testWidgets('Beranda Dune saat memuat dan saat gagal', (tester) async {
    await setUpApp(Appearance.duneDay);
    dashboard.state.value = const ResourceState.loading();
    await show(tester, const MainShellPage());
    expect(find.byType(DuneHomeGate), findsOneWidget);
    expect(find.text('Saldo periode ini'), findsNothing);

    dashboard.state.value = const ResourceState.error('Gagal memuat.');
    await tester.pump();
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    expect(dashboard.retries, 1);
  });

  for (final page in ['Beranda', 'Profil', 'Sampul']) {
    testWidgets('$page Dune tidak meluap di 320 px dengan teks 200%', (
      tester,
    ) async {
      await setUpApp(Appearance.duneDay);
      if (page == 'Profil') Get.find<MainShellController>().select(3);
      await show(
        tester,
        page == 'Sampul' ? const DuneCoverPage() : const MainShellPage(),
        textScale: 2,
        size: const Size(320, 640),
      );
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('Profil Dune: ubah nama dan bahasa lewat sheet', (tester) async {
    await setUpApp(Appearance.duneNight);
    Get.find<MainShellController>().select(3);
    await show(tester, const MainShellPage());
    await tester.tap(find.text('Ikzy'));
    await tester.pumpAndSettle();
    expect(
      DuneTokens.maybeOf(tester.element(find.byType(TextField))),
      same(DuneTokens.night),
    );
    await tester.enterText(find.byType(TextField), 'Ikhsan');
    await tester.tap(find.text('Simpan nama'));
    await tester.pumpAndSettle();
    expect(find.text('Ikhsan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sampul Profil bisa digeser', (tester) async {
    await setUpApp(Appearance.duneNight);
    Get.find<MainShellController>().select(3);
    await show(tester, const MainShellPage());
    ProfileCover shown() =>
        tester.widget<DuneCover>(find.byType(DuneCover)).cover;
    expect(shown(), ProfileCover.gold);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(shown(), ProfileCover.faces);
  });

  testWidgets('atur sampul: pilih, urutkan, dan geser posisinya', (
    tester,
  ) async {
    await setUpApp(Appearance.duneNight);
    await show(tester, const DuneCoverPage());
    Finder check(String name) =>
        find.bySemanticsLabel('Tampilkan $name di Profil');

    await tester.tap(check('Gurun Arrakis'));
    await tester.pumpAndSettle();
    await tester.tap(check('Paul dan Alia'));
    await tester.pumpAndSettle();
    expect(covers.order, [ProfileCover.faces, ProfileCover.desert]);

    // Menyeret ke bawah memperlihatkan bagian atas gambar.
    await tester.tap(find.bySemanticsLabel('Lihat Gurun Arrakis'));
    await tester.pumpAndSettle();
    final before = covers.frameOf(ProfileCover.desert).y;
    await tester.dragFrom(const Offset(195, 160), const Offset(0, 60));
    expect(covers.frameOf(ProfileCover.desert).y, lessThan(before));
    expect(covers.frameOf(ProfileCover.desert).x, 0);

    await tester.tap(check('Mata biru'));
    await tester.tap(check('Gurun Arrakis'));
    await tester.pump();
    expect(covers.order, [ProfileCover.desert], reason: 'sisakan satu');
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  group('penyimpanan sampul', () {
    late Directory folder;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      folder = Directory.systemTemp.createTempSync('sampul');
    });
    tearDown(() => folder.deleteSync(recursive: true));

    ProfileCoverService service() => ProfileCoverService(
      SharedPrefsService(),
      directory: () async => folder,
    );

    test('foto, urutan, dan posisi terbaca lagi setelah app dibuka', () async {
      final first = service();
      first.toggle(ProfileCover.gold);
      await first.setPhoto('assets/dune/gurun-siang.webp');
      first.setFrame(ProfileCover.photo, const CoverFrame(zoom: 9, y: 0.5));
      await Future<void>.delayed(const Duration(milliseconds: 500));

      final second = service();
      await second.load();
      expect(second.order, [ProfileCover.faces, ProfileCover.photo]);
      expect(second.frameOf(ProfileCover.photo).zoom, CoverFrame.maxZoom);
      expect(second.frameOf(ProfileCover.photo).y, 0.5);
      expect(second.photo.value!.ratio, greaterThan(1));

      await second.removePhoto();
      expect(folder.listSync(), isEmpty);
      expect(second.order, [ProfileCover.faces]);
    });

    test('berkas yang bukan gambar ditolak tanpa mengubah sampul', () async {
      final covers = service();
      await expectLater(covers.setPhoto('pubspec.yaml'), throwsA(anything));
      expect(covers.photo.value, isNull);
      expect(covers.order, ProfileCoverService.defaultOrder);
      expect(folder.listSync(), isEmpty);
    });

    test('hapus semua data ikut menghapus foto', () async {
      final covers = Get.put(service());
      await covers.setPhoto('assets/dune/gurun-siang.webp');
      await ProfileCoverService.resetIfRegistered();
      expect(folder.listSync(), isEmpty);
      expect(covers.order, ProfileCoverService.defaultOrder);
    });
  });
}
