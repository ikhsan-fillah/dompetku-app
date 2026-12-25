import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_swipe_row.dart';
import '../../../core/widgets/motion.dart';
import '../../transaction/models/transaction_model.dart';
import '../controllers/category_detail_controller.dart';
import '../services/category_detail_service.dart';

/// Isi Detail kategori di tema Dune (L52): nama kategori, total 50 piksel
/// yang bergulir per digit, jumlah transaksi, lalu satu kartu kaca per hari
/// dengan "Keluar N" (atau "Masuk N") di kepalanya. Data dan aturan sama
/// dengan tampilan klasik; mengetuk baris membuka lembar ubah.
class DuneCategoryDetailBody extends StatelessWidget {
  const DuneCategoryDetailBody({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.onEdit,
    this.now,
  });

  final CategoryDetailController controller;
  final ScrollController scrollController;
  final void Function(TransactionModel transaction) onEdit;

  /// Untuk pratinjau dan tes; bawaannya jam sekarang.
  final DateTime Function()? now;

  /// "12.40, GoPay": jam, lalu sumber bila ada.
  static String timeAndSource(TransactionModel t) {
    final at = t.transactionDate.toLocal();
    final time =
        '${at.hour.toString().padLeft(2, '0')}.${at.minute.toString().padLeft(2, '0')}';
    final source = t.merchantOrSource;
    return source == null || source.isEmpty ? time : '$time, $source';
  }

  String _dayLabel(DateTime date) {
    final current = (now ?? DateTime.now)();
    final today = DateTime(current.year, current.month, current.day);
    final diff = today.difference(DateTime(date.year, date.month, date.day));
    if (diff.inDays == 0 || diff.inDays == 1) {
      return DateLabel.relativeDay(date, now: current);
    }
    return '${AppLanguage.weekdayLong(date.weekday)}, ${date.day} ${AppLanguage.monthShort(date.month)}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final category = controller.category.value;
    final summary = controller.summary.value;
    final groups = controller.groups;
    final color = DuneCategory.color(tokens, category?.colorValue ?? 0xFF90A4AE);
    final isIncome = category?.type == TransactionType.income;
    return ListView.builder(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(
        16,
        18,
        16,
        40 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: groups.length + 1 + (controller.isLoadingMore.value ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 84),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 26,
                  child: Row(
                    children: [
                      Icon(
                        DuneCategory.icon(category?.iconKey ?? 'more_horiz'),
                        size: 19,
                        color: color,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          category?.displayName ?? 'Detail kategori'.tr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DuneText.title(context, size: 17),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 60,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RollingText(
                      formatIdr(summary?.total ?? 0),
                      style: DuneText.amount(context, size: 50).copyWith(
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary?.count == 1
                      ? '1 transaksi'.tr
                      : '@count transaksi'.trParams({
                          'count': '${summary?.count ?? 0}',
                        }),
                  style: DuneText.body(
                    context,
                    size: 14.5,
                    weight: FontWeight.w400,
                    height: 22 / 14.5,
                    color: tokens.isDay ? tokens.textSoft : const Color(0xFFFFF6E6),
                  ),
                ),
              ],
            ),
          );
        }
        if (index == groups.length + 1) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: AppSpinner()),
          );
        }
        final group = groups[index - 1];
        return _DayCard(
          label: _dayLabel(group.date),
          group: group,
          isIncome: isIncome,
          icon: DuneCategory.icon(category?.iconKey ?? 'more_horiz'),
          color: color,
          onEdit: onEdit,
        );
      },
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.label,
    required this.group,
    required this.isIncome,
    required this.icon,
    required this.color,
    required this.onEdit,
  });

  final String label;
  final TransactionDayGroup group;
  final bool isIncome;
  final IconData icon;
  final Color color;
  final void Function(TransactionModel transaction) onEdit;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final total = group.transactions.fold<int>(0, (sum, t) => sum + t.amount);
    final headStyle = DuneText.body(
      context,
      size: 13,
      weight: FontWeight.w600,
      height: 20 / 13,
      color: tokens.textSoft,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Row(
              children: [
                Expanded(child: Text(label, style: headStyle)),
                Text(
                  (isIncome ? 'Masuk @amount' : 'Keluar @amount').trParams({
                    'amount': formatIdrPlain(total),
                  }),
                  style: headStyle,
                ),
              ],
            ),
          ),
          DunePanel(
            padding: const EdgeInsets.symmetric(vertical: 1.5),
            // Baris yang digeser tidak keluar dari kartunya.
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, t) in group.transactions.indexed) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        height: 1,
                        child: ColoredBox(color: tokens.hairline),
                      ),
                    ),
                  // Hanya geser kanan (ubah), sama dengan aksi klasiknya.
                  DuneSwipeRow(
                    key: ValueKey('category-tx-${t.id}'),
                    height: null,
                    onEdit: () => onEdit(t),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: () => onEdit(t),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                DuneIconDisc(icon: icon, color: color),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: DuneText.body(
                                          context,
                                          weight: FontWeight.w600,
                                          height: 23 / 15,
                                        ),
                                      ),
                                      Text(
                                        DuneCategoryDetailBody.timeAndSource(t),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: DuneText.body(
                                          context,
                                          size: 12.5,
                                          weight: FontWeight.w400,
                                          height: 19 / 12.5,
                                          color: tokens.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                DuneRowAmount(
                                  formatIdr(t.amount),
                                  isIncome: t.type == TransactionType.income,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}
