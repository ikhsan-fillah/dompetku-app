import 'package:dompetku_app/core/utils/date_label.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rentang dalam satu bulan', () {
    final range = DateRange(
      start: DateTime(2026, 9, 1),
      end: DateTime(2026, 9, 29),
    );
    expect(DateLabel.range(range), '1 – 29 Sep 2026');
  });

  test('rentang lintas bulan dalam satu tahun', () {
    final range = DateRange(
      start: DateTime(2026, 7, 1),
      end: DateTime(2026, 9, 29),
    );
    expect(DateLabel.range(range), '1 Jul – 29 Sep 2026');
  });

  test('rentang lintas tahun', () {
    final range = DateRange(
      start: DateTime(2025, 12, 1),
      end: DateTime(2026, 1, 5),
    );
    expect(DateLabel.range(range), '1 Des 2025 – 5 Jan 2026');
  });

  test('satu hari saja', () {
    final range = DateRange(
      start: DateTime(2026, 9, 29),
      end: DateTime(2026, 9, 29),
    );
    expect(DateLabel.range(range), '29 Sep 2026');
  });

  test('hari dan tanggal untuk kepala Beranda', () {
    expect(DateLabel.weekdayDate(DateTime(2026, 12, 24)), 'Kamis, 24 Desember');
    expect(DateLabel.weekdayDate(DateTime(2026, 12, 19)), 'Sabtu, 19 Desember');
    expect(
      DateLabel.weekdayDate(DateTime(2026, 12, 20)),
      'Minggu, 20 Desember',
    );
  });

  test('bulan penuh dikenali dari rentang bulan berjalan atau utuh', () {
    expect(
      DateLabel.monthOf(
        DateRange(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 24)),
      ),
      12,
    );
    expect(
      DateLabel.monthOf(
        DateRange(start: DateTime(2026, 9, 1), end: DateTime(2026, 9, 30)),
      ),
      9,
    );
    expect(
      DateLabel.monthOf(
        DateRange(start: DateTime(2026, 12, 3), end: DateTime(2026, 12, 24)),
      ),
      isNull,
    );
    expect(
      DateLabel.monthOf(
        DateRange(start: DateTime(2026, 11, 1), end: DateTime(2026, 12, 24)),
      ),
      isNull,
    );
  });

  test('shortDay: tahun hanya bila bukan tahun ini', () {
    final now = DateTime(2026, 12, 24);
    expect(DateLabel.shortDay(DateTime(2026, 12, 19), now: now), '19 Des');
    expect(DateLabel.shortDay(DateTime(2025, 3, 2), now: now), '2 Mar 2025');
  });
}
