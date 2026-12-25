import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/models/budget_view_model.dart';
import 'package:dompetku_app/features/budget/views/worm_alert_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

BudgetViewModel _item({int? categoryId = 4, int used = 268600}) =>
    BudgetViewModel(
      budget: BudgetModel(
        id: 1,
        name: 'Belanja',
        categoryId: categoryId,
        amountLimit: 250000,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        isArchived: false,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
      used: used,
    );

void main() {
  tearDown(Get.reset);

  Future<void> show(
    WidgetTester tester,
    Appearance appearance,
    double scale,
    Widget page,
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
        home: page,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  /// Teks sebuah elemen berkunci; "Rp" dan angkanya dirangkai spasi tak
  /// terputus, jadi disamakan ke spasi biasa.
  String text(WidgetTester tester, String key) {
    final keyed = find.byKey(Key(key));
    final finder = tester.widget(keyed) is Text
        ? keyed
        : find.descendant(of: keyed, matching: find.byType(Text)).first;
    return tester.widget<Text>(finder).data!.replaceAll('\u00A0', ' ');
  }

  for (final appearance in Appearance.values) {
    for (final scale in [1.0, 1.3]) {
      final tag = '$appearance @ $scale';

      testWidgets('Tanda cacing $tag menampilkan angka dan dua aksi', (
        tester,
      ) async {
        await show(
          tester,
          appearance,
          scale,
          WormAlertPage(item: _item(), now: () => DateTime(2026, 12, 19)),
        );
        expect(text(tester, 'worm-title'), 'Belanja, Desember');
        expect(text(tester, 'worm-over'), 'Lewat Rp 18.600');
        final detail = text(tester, 'worm-detail');
        expect(detail, contains('Rp 268.600'));
        expect(detail, contains('Rp 250.000'));
        expect(detail, contains('12 hari'));
        expect(find.text('Atur ulang anggaran'), findsOneWidget);
        expect(find.text('Lihat transaksi Belanja'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('tanpa kategori tidak ada tombol lihat transaksi', (
    tester,
  ) async {
    await show(
      tester,
      Appearance.duneNight,
      1,
      WormAlertPage(
        item: _item(categoryId: null),
        now: () => DateTime(2026, 12, 19),
      ),
    );
    expect(find.text('Atur ulang anggaran'), findsOneWidget);
    expect(find.textContaining('Lihat transaksi'), findsNothing);
  });

  testWidgets(
    'periode yang sudah berakhir dan hari terakhir diberi kalimat sendiri',
    (tester) async {
      await show(
        tester,
        Appearance.classic,
        1,
        WormAlertPage(item: _item(), now: () => DateTime(2027, 1, 3)),
      );
      expect(
        text(tester, 'worm-detail'),
        contains('Periode ini sudah berakhir.'),
      );

      await show(
        tester,
        Appearance.classic,
        1,
        WormAlertPage(item: _item(), now: () => DateTime(2026, 12, 31)),
      );
      expect(
        text(tester, 'worm-detail'),
        contains('Hari terakhir periode ini.'),
      );
    },
  );

  testWidgets('anggaran yang tidak lagi lewat batas menampilkan pesan tenang', (
    tester,
  ) async {
    await show(
      tester,
      Appearance.duneNight,
      1,
      WormAlertPage(
        item: _item(used: 100000),
        now: () => DateTime(2026, 12, 19),
      ),
    );
    expect(find.byKey(const Key('worm-title')), findsNothing);
    expect(
      find.text('Anggaran ini tidak lagi melewati batas.'),
      findsOneWidget,
    );
  });
}
