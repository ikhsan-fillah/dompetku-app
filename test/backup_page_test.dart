import 'package:dompetku_app/core/database/database_constants.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/backup/controllers/backup_controller.dart';
import 'package:dompetku_app/features/backup/pages/backup_page.dart';
import 'package:dompetku_app/features/backup/services/excel_export.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/dune_asset.dart';

class _Controller extends GetxController implements BackupController {
  @override
  final counts = <String, int>{
    DatabaseTables.transactions: 128,
    DatabaseTables.budgets: 6,
    DatabaseTables.categories: 15,
  }.obs;
  @override
  final lastBackupAt = Rxn<DateTime>();
  @override
  final period = ExportPeriod.thisMonth.obs;
  @override
  final busy = false.obs;

  var backups = 0;

  @override
  int countOf(String table) => counts[table] ?? 0;

  @override
  Future<String?> createBackup() async {
    backups++;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  late _Controller controller;

  Future<void> open(
    WidgetTester tester,
    Appearance appearance,
    double scale,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    controller = _Controller();
    Get.put<BackupController>(controller);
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
        home: const BackupPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final appearance in Appearance.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('$appearance @ $scale: ringkasan, periode, petunjuk Drive', (
        tester,
      ) async {
        await open(tester, appearance, scale);
        if (appearance != Appearance.classic) {
          expect(
            findDuneAsset(
              appearance == Appearance.duneDay
                  ? 'gurun-siang-buram'
                  : 'gurun-malam-buram',
            ),
            findsOneWidget,
          );
        }
        final dune = appearance != Appearance.classic;
        final summary = tester
            .widget<Text>(find.byKey(const Key('backup-summary')))
            .data!;
        if (dune) {
          // Rancangan Dune: ringkasan sekalimat dengan petunjuk menu bagikan.
          expect(summary, contains('128 transaksi'));
        } else {
          expect(summary, '128 transaksi · 6 anggaran · 15 kategori');
        }
        expect(
          tester.widget<Text>(find.byKey(const Key('backup-last'))).data,
          'Belum pernah',
        );

        if (dune) {
          // Periode dipilih di lembar ekspor, bukan di halaman.
          await tester.tap(find.byKey(const Key('backup-export')));
          await tester.pumpAndSettle();
        } else {
          await tester.scrollUntilVisible(
            find.byKey(const Key('period-all')),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(find.byKey(const Key('period-all')));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(const Key('period-all')));
        await tester.pumpAndSettle();
        expect(controller.period.value, ExportPeriod.all);

        // Berkas dibuat lalu dibagikan; app tidak mengaku sudah tersimpan.
        if (dune) {
          expect(summary, contains('menu bagikan'));
          expect(summary, isNot(contains('tersimpan')));
        } else {
          await tester.scrollUntilVisible(
            find.byKey(const Key('backup-drive-hint')),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          final hint = tester
              .widget<Text>(find.byKey(const Key('backup-drive-hint')))
              .data!;
          expect(hint, contains('menu bagikan'));
          expect(hint, isNot(contains('tersimpan')));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Dune: ketuk Buat cadangan memanggil pembuat cadangan', (
    tester,
  ) async {
    await open(tester, Appearance.duneNight, 1);
    await tester.tap(find.byKey(const Key('backup-create')));
    await tester.pumpAndSettle();
    expect(controller.backups, 1);
    // Biarkan gelembung proses selesai terbang supaya tak ada timer tersisa.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });
}
