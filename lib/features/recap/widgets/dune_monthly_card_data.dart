import '../../calendar/services/spending_calendar_service.dart';
import '../../../core/i18n/app_language.dart';
import '../services/recap_calculation_service.dart';
import '../services/recap_data_loader.dart';
import 'recap_widgets.dart';

/// Data yang dipakai bersama oleh kartu-kartu Rekap bulanan bertema Dune.
class MonthlyCardData {
  MonthlyCardData({
    required this.recap,
    required this.data,
    required this.cardCount,
    required this.streakDays,
  }) : name = recapMonthNames[recap.month - 1],
       short = recapMonthShort[recap.month - 1],
       prevName = recapMonthNames[(recap.month + 10) % 12],
       nextName = recapMonthNames[recap.month % 12],
       recordedDays = SpendingCalendarService.recordedDays(
         data.transactions,
         data.noSpend,
       ).where((d) => d.year == recap.year && d.month == recap.month).length;

  final MonthlyRecap recap;
  final RecapData data;
  final int cardCount;

  /// Hari penuh tercatat tanpa putus (bulan lewat); null bila ada yang bolong.
  final int? streakDays;
  final String name;
  final String short;
  final String prevName;
  final String nextName;
  final int recordedDays;

  String categoryName(int id) => data.categoryName(id);

  List<String> get weekdayHeaders => AppLanguage.isEnglish
      ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
      : const ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
}
