import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/skin.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../controllers/calendar_controller.dart';
import '../services/spending_calendar_service.dart';
import '../widgets/moon_disc.dart';
import 'dune_calendar_page.dart';

/// Kalender: tiap hari satu bulan kecil yang makin penuh bila pengeluarannya
/// makin besar, dengan runtun hari tercatat dan tambal hari kosong.
class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: Builder(
              builder: (context) => DunePage(
                scene: DuneScene.kalender,
                title: 'Kalender'.tr,
                child: const DuneCalendarBody(),
              ),
            ),
          )
        : Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  AppTitleBar(title: 'Kalender'.tr),
                  const SizedBox(height: 14),
                  const Expanded(child: _Content()),
                ],
              ),
            ),
          ),
  );
}

class _Content extends StatelessWidget {
  const _Content();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CalendarController>();
    final skin = Skin.of(context);
    return Obx(() {
      final state = controller.state.value;
      final days = state.data;
      // Selalu membaca Rx lain di sini supaya Obx punya yang diamati.
      final month = controller.month.value;
      if (days == null) {
        switch (state.status) {
          case ResourceStatus.error:
            return Center(
              child: _Failed(
                message: state.message ?? 'Gagal memuat kalender.'.tr,
                onRetry: controller.load,
              ),
            );
          default:
            return skin.isDune
                ? const Center(child: AppSpinner())
                : const ListSkeleton(rows: 4);
        }
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          _Streak(count: controller.streak.value),
          const SizedBox(height: 12),
          _Surface(
            child: Column(
              children: [
                _MonthBar(controller: controller, month: month),
                const SizedBox(height: 8),
                const _Weekdays(),
                const SizedBox(height: 4),
                _Grid(
                  days: days,
                  month: month,
                  selected: controller.selected.value,
                  today: controller.today,
                  onSelect: controller.select,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Detail(controller: controller),
          const SizedBox(height: 12),
          Text(
            'Bulan penuh berarti pengeluaran hari itu tiga kali rata-rata harian bulan ini atau lebih.'
                .tr,
            style: skin.body(context, size: 12, color: skin.mut),
          ),
        ],
      );
    });
  }
}

/// Bingkai satu blok: kaca di Dune, kartu di klasik.
class _Surface extends StatelessWidget {
  const _Surface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Skin.of(context).isDune) {
      return DunePanel(padding: const EdgeInsets.all(12), child: child);
    }
    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(AppSpacing.card),
      child: child,
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    if (skin.isDune) {
      return DuneMessage(
        icon: DuneIcons.peringatan,
        title: message,
        action: DuneButton(label: 'Coba lagi'.tr, onPressed: onRetry),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          AppButton(label: 'Coba lagi'.tr, onPressed: onRetry, expand: false),
        ],
      ),
    );
  }
}

class _Streak extends StatelessWidget {
  const _Streak({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final row = Row(
      children: [
        Icon(
          skin.isDune ? DuneIcons.kalender : LucideIcons.calendarDays,
          size: 24,
          color: skin.accent,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            container: true,
            label: count == 0
                ? 'Belum ada runtun hari tercatat'.tr
                : 'Runtun @count hari tercatat'.trParams({'count': '$count'}),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 0
                      ? 'Belum ada runtun'.tr
                      : 'Runtun @count hari'.trParams({'count': '$count'}),
                  key: const Key('calendar-streak'),
                  style: skin.display(context, size: 20),
                ),
                const SizedBox(height: 2),
                Text(
                  'Hari dengan catatan atau tanda tidak belanja, berurutan sampai hari ini.'
                      .tr,
                  style: skin.body(context, size: 12, color: skin.mut),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    return _Surface(child: row);
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({required this.controller, required this.month});

  final CalendarController controller;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    Widget arrow({
      required IconData icon,
      required String label,
      required VoidCallback? onTap,
      required Key key,
    }) => Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        key: key,
        onTap: onTap,
        radius: 26,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icon,
            size: 20,
            color: onTap == null ? skin.mut.withValues(alpha: 0.4) : skin.ink,
          ),
        ),
      ),
    );

    return Row(
      children: [
        arrow(
          key: const Key('calendar-prev'),
          icon: skin.isDune ? DuneIcons.kembali : LucideIcons.chevronLeft,
          label: 'Bulan sebelumnya'.tr,
          onTap: controller.previousMonth,
        ),
        Expanded(
          child: Text(
            '${AppLanguage.monthLong(month.month)} ${month.year}',
            key: const Key('calendar-month'),
            textAlign: TextAlign.center,
            style: skin.display(context, size: 18),
          ),
        ),
        arrow(
          key: const Key('calendar-next'),
          icon: skin.isDune ? DuneIcons.kanan : LucideIcons.chevronRight,
          label: 'Bulan berikutnya'.tr,
          onTap: controller.canGoNext ? controller.nextMonth : null,
        ),
      ],
    );
  }
}

class _Weekdays extends StatelessWidget {
  const _Weekdays();

  static const _names = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return ExcludeSemantics(
      child: Row(
        children: [
          for (final name in _names)
            Expanded(
              child: Text(
                name.tr,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: skin.body(
                  context,
                  size: 11,
                  weight: FontWeight.w700,
                  color: skin.mut,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.days,
    required this.month,
    required this.selected,
    required this.today,
    required this.onSelect,
  });

  final List<CalendarDay> days;
  final DateTime month;
  final DateTime? selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    // Pekan mulai Senin; weekday 1 = Senin.
    final lead = DateTime(month.year, month.month).weekday - 1;
    final cells = <CalendarDay?>[for (var i = 0; i < lead; i++) null, ...days];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return Column(
      children: [
        for (var row = 0; row < cells.length; row += 7)
          Row(
            children: [
              for (final day in cells.sublist(row, row + 7))
                Expanded(
                  child: day == null
                      ? const SizedBox(height: 60)
                      : _Cell(
                          day: day,
                          selected: day.date == selected,
                          isToday: day.date == today,
                          isFuture: day.date.isAfter(today),
                          onTap: () => onSelect(day.date),
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

String _dayLabel(CalendarDay day, {required bool isFuture}) {
  final head = '${day.date.day} ${AppLanguage.monthLong(day.date.month)}';
  final String info;
  if (isFuture) {
    info = 'Belum tiba'.tr;
  } else if (day.noSpend) {
    info = 'Ditandai tidak belanja'.tr;
  } else if (day.spent > 0) {
    info = 'Pengeluaran @amount'.trParams({'amount': formatIdr(day.spent)});
  } else if (day.count > 0) {
    info = 'Tanpa pengeluaran'.tr;
  } else {
    info = 'Belum ada catatan'.tr;
  }
  return '$head, $info';
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final CalendarDay day;
  final bool selected;
  final bool isToday;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final dim = isFuture;
    final color = dim ? skin.mut.withValues(alpha: 0.5) : skin.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: _dayLabel(day, isFuture: isFuture),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: Key('calendar-day-${day.date.day}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 60,
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? skin.accent.withValues(alpha: 0.16) : null,
            border: selected
                ? Border.all(color: skin.accent, width: 1.4)
                : isToday
                ? Border.all(color: skin.line)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.date.day}',
                maxLines: 1,
                style: skin.body(
                  context,
                  size: 12,
                  weight: isToday ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              MoonDisc(
                size: 26,
                fill: day.fill,
                lit: skin.accent,
                rim: dim ? skin.line.withValues(alpha: 0.5) : skin.mut,
                recorded: day.recorded && !isFuture,
                patched: day.noSpend,
                glow: day.splurge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.controller});

  final CalendarController controller;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final day = controller.selectedDay;
    final failure = controller.actionError.value;
    if (day == null) return const SizedBox.shrink();
    final isFuture = day.date.isAfter(controller.today);

    final lines = <Widget>[];
    Text line(String text, {bool strong = false, Color? color}) => Text(
      text,
      style: skin.body(
        context,
        size: strong ? 15 : 13,
        weight: strong ? FontWeight.w700 : FontWeight.w500,
        color: color ?? (strong ? skin.ink : skin.ink2),
      ),
    );

    if (isFuture) {
      lines.add(line('Belum tiba'.tr));
    } else if (day.noSpend) {
      lines.add(line('Ditandai tidak belanja'.tr, strong: true));
    } else if (day.count > 0) {
      lines.add(
        line(
          day.spent > 0
              ? 'Pengeluaran @amount'.trParams({'amount': formatIdr(day.spent)})
              : 'Tanpa pengeluaran'.tr,
          strong: true,
        ),
      );
      lines.add(line('@count transaksi'.trParams({'count': '${day.count}'})));
      final biggest = day.biggest;
      if (biggest != null && day.count > 1) {
        lines.add(
          line(
            'Terbesar: @title (@amount)'.trParams({
              'title': biggest.title,
              'amount': formatIdr(biggest.amount),
            }),
          ),
        );
      }
      if (day.splurge) {
        lines.add(
          line(
            'Hari boros: tiga kali rata-rata harian atau lebih'.tr,
            color: skin.accent,
          ),
        );
      }
    } else if (day.canPatch) {
      lines.add(line('Belum ada catatan'.tr, strong: true));
      lines.add(line('Tandai bila kamu memang tidak belanja hari itu.'.tr));
    } else {
      lines.add(line('Belum ada catatan'.tr, strong: true));
    }

    Widget? action;
    if (day.noSpend) {
      action = AppButton(
        key: const Key('calendar-unpatch'),
        label: 'Urungkan tanda'.tr,
        kind: AppButtonKind.outline,
        onPressed: () => controller.unpatch(day),
      );
    } else if (day.canPatch) {
      action = AppButton(
        key: const Key('calendar-patch'),
        label: 'Tandai tidak belanja'.tr,
        icon: skin.isDune ? DuneIcons.centang : LucideIcons.check,
        onPressed: () => controller.patch(day),
      );
    }

    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            DateLabel.day(day.date),
            key: const Key('calendar-detail-date'),
            style: skin.display(context, size: 18),
          ),
          const SizedBox(height: 8),
          for (final (i, w) in lines.indexed) ...[
            if (i > 0) const SizedBox(height: 3),
            w,
          ],
          if (failure != null) ...[
            const SizedBox(height: 8),
            Text(
              failure,
              style: skin.body(context, size: 12.5, color: skin.alert),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 12), action],
        ],
      ),
    );
  }
}
