import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/utils/formatter.dart';
import '../models/monthly_trend.dart';

/// Ringkasan teks grafik harian untuk pembaca layar, dipakai di kedua tema:
/// total, rata-rata, dan hari terbesar. Grafiknya sendiri hanya gambar.
String trendSummary(MonthlyTrend trend) {
  final income = trend.type == TransactionType.income;
  final month = '${AppLanguage.monthLong(trend.month.month)} ${trend.month.year}';
  final peak = trend.peakIndex;
  if (peak == null) {
    return (income
            ? 'Pemasukan per hari, @month. Belum ada pemasukan.'
            : 'Pengeluaran per hari, @month. Belum ada pengeluaran.')
        .trParams({'month': month});
  }
  return (income
          ? 'Pemasukan per hari, @month. Total @total, rata-rata @average per hari, tertinggi @peak pada tanggal @day.'
          : 'Pengeluaran per hari, @month. Total @total, rata-rata @average per hari, tertinggi @peak pada tanggal @day.')
      .trParams({
        'month': month,
        'total': formatIdr(trend.total),
        'average': formatIdr(trend.average.round()),
        'peak': formatIdr(trend.peakAmount),
        'day': '${peak + 1}',
      });
}
