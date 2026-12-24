import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/widgets/app_date_picker.dart';
import 'package:dompetku_app/core/widgets/app_state_view.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(Get.reset);

  Future<void> pump(
    WidgetTester tester,
    Widget home,
    Appearance appearance,
    double scale,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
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
        home: home,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Halaman dengan tombol yang membuka pemilih tanggal, di dalam tema yang
  /// sama dengan halaman asalnya.
  Widget pickerHost(Appearance appearance, void Function(DateTime?) onPicked) {
    Widget button(BuildContext context) => Center(
      child: ElevatedButton(
        key: const Key('open-picker'),
        onPressed: () async => onPicked(
          await showAppDatePicker(
            context,
            initialDate: DateTime(2026, 12, 23),
            firstDate: DateTime(2026),
            lastDate: DateTime(2026, 12, 31),
          ),
        ),
        child: const Text('Buka'),
      ),
    );
    return appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: Builder(
              builder: (context) =>
                  DunePage(title: 'Uji', child: button(context)),
            ),
          )
        : Scaffold(body: Builder(builder: button));
  }

  for (final appearance in Appearance.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('Pilih tanggal $appearance @ $scale', (tester) async {
        DateTime? picked;
        await pump(
          tester,
          pickerHost(appearance, (value) => picked = value),
          appearance,
          scale,
        );
        await tester.tap(find.byKey(const Key('open-picker')));
        await tester.pumpAndSettle();
        expect(find.text('Pilih tanggal'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.byKey(const ValueKey('date-2026-12-15')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('date-2026-12-15')));
        await tester.pumpAndSettle();
        // Di teks besar lembar Dune bisa digulir; tombol dibawa ke layar.
        await tester.ensureVisible(find.text('Pilih'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih'));
        await tester.pumpAndSettle();
        expect(picked, DateTime(2026, 12, 15));
      });
    }
  }

  for (final appearance in Appearance.values) {
    testWidgets('Memuat, kosong, dan gagal $appearance', (tester) async {
      var retried = 0;
      final body = Column(
        children: [
          const SizedBox(height: 60, child: AppLoadingView()),
          Expanded(
            child: AppEmptyView(title: 'Kosong', message: 'Belum ada data.'),
          ),
          Expanded(
            child: AppErrorView(
              message: 'Gagal memuat.',
              onRetry: () => retried++,
            ),
          ),
        ],
      );
      await pump(
        tester,
        appearance.isDune
            ? DuneScope(
                isDay: appearance == Appearance.duneDay,
                child: Builder(
                  builder: (context) => DunePage(title: 'Uji', child: body),
                ),
              )
            : Scaffold(body: body),
        appearance,
        1.3,
      );
      expect(find.text('Kosong'), findsOneWidget);
      // Dune memakai pesan sebagai judul besar; klasik memakai judul tetap.
      expect(
        find.text(appearance.isDune ? 'Gagal memuat.' : 'Terjadi kendala'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Coba lagi'));
      await tester.pump();
      await tester.tap(find.text('Coba lagi'));
      expect(retried, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
