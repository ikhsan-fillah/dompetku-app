import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/home/widgets/period_picker_sheet.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/theme/category_style.dart';
import 'package:dompetku_app/core/widgets/sort_filter_sheet.dart';
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/widgets/app_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'transaksi_harness.dart';

void main() {
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    final s = RenderKit.suffix(appearance);
    testWidgets('render Urutkan $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      await kit.show(
        DuneScope(
          isDay: appearance == Appearance.duneDay,
          child: const Scaffold(body: SizedBox.expand()),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      showSortFilterSheet<String>(
        context,
        value: SortFilterValue<String>(
          sort: 'Terbesar',
          categoryIds: const {1, 3},
          minAmount: 20000,
          range: DateTimeRange(
            start: DateTime(2026, 12),
            end: DateTime(2026, 12, 19),
          ),
        ),
        defaultSort: 'Terbaru',
        sortOptions: const [
          'Terbaru',
          'Terlama',
          'Terbesar',
          'Terkecil',
          'Nama A-Z',
        ],
        sortLabel: (v) => v,
        categories: [
          for (final c in sampleCategories())
            FilterCategory(
              id: c.id!,
              name: c.name,
              iconKey: c.iconKey,
              color: CategoryStyle.color(c.colorValue),
              isIncome: c.type == TransactionType.income,
            ),
        ],
        countFor: (_) async => 14,
      );
      await tester.pump(const Duration(milliseconds: 900));
      await kit.shot('L13-$s');
    });
    testWidgets('render Tanggal $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      await kit.show(
        DuneScope(
          isDay: appearance == Appearance.duneDay,
          child: const Scaffold(body: SizedBox.expand()),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      showAppDatePicker(
        context,
        initialDate: DateTime(2026, 12, 12),
        firstDate: DateTime(2000),
        lastDate: DateTime(2026, 12, 31),
        title: 'Pilih tanggal',
      );
      await tester.pump(const Duration(milliseconds: 900));
      await kit.shot('L26-$s');
    });
    testWidgets('render Rentang $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      await kit.show(
        DuneScope(
          isDay: appearance == Appearance.duneDay,
          child: const Scaffold(body: SizedBox.expand()),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      showAppDateRangePicker(
        context,
        initialRange: DateTimeRange(
          start: DateTime(2026, 12),
          end: DateTime(2026, 12, 19),
        ),
        firstDate: DateTime(2000),
        lastDate: DateTime(2026, 12, 31),
      );
      await tester.pump(const Duration(milliseconds: 900));
      await kit.shot('L27-$s');
    });
    testWidgets('render Periode $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      await kit.show(
        DuneScope(
          isDay: appearance == Appearance.duneDay,
          child: const Scaffold(body: SizedBox.expand()),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      PeriodPickerSheet.showFor(
        context,
        PeriodSource.range(
          range: DateRange.fromPreset(DateRangePreset.currentMonth),
          apply: (_) async {},
        ),
      );
      await tester.pump(const Duration(milliseconds: 900));
      await kit.shot('L25-$s');
    });
  }
}
