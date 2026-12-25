import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_fold.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_swipe_row.dart';
import '../../../core/widgets/motion.dart';
import '../controllers/recurring_controller.dart';
import '../models/recurring_rule.dart';
import '../services/recurring_generator.dart';
import '../services/recurring_totals.dart';

/// Tinta gelap di atas gurun siang yang terang (judul dan total). Sama di
/// Malam dan Siang karena gambar atasnya selalu gurun siang.
const _skyInk = Color(0xFF33200F);

/// Satu aturan beserta tanggal jatuh tempo berikutnya.
class _Entry {
  const _Entry(this.rule, this.next, this.days);

  final RecurringRule rule;
  final DateTime? next;
  final int days;
}

/// Halaman Transaksi berulang untuk tema Dune: gurun siang di atas, total
/// tagihan tetap per bulan 46 px, lalu daftar menurut jatuh tempo. Baris
/// terdekat paling besar dan terang; makin jauh makin kecil dan redup
/// (`fokus`). Ketuk baris untuk membuka rincian (`lipat`): jeda, ubah, hapus.
class DuneRecurringView extends StatelessWidget {
  const DuneRecurringView({
    super.key,
    required this.controller,
    required this.title,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final RecurringController controller;
  final String title;
  final VoidCallback onAdd;
  final void Function(RecurringRule rule) onEdit;
  final Future<bool> Function(RecurringRule rule) onDelete;

  List<_Entry> _entries(List<RecurringRule> rules) {
    final now = controller.now();
    final today = DateTime(now.year, now.month, now.day);
    const generator = RecurringGenerator();
    final entries = [
      for (final rule in rules)
        () {
          final next = rule.isActive ? generator.nextOn(rule, today) : null;
          return _Entry(rule, next, next?.difference(today).inDays ?? 0);
        }(),
    ];
    entries.sort((a, b) {
      // Yang aktif menurut jatuh tempo (lalu jumlah terbesar), yang dijeda di
      // akhir.
      if (a.next == null && b.next == null) {
        return b.rule.amount.compareTo(a.rule.amount);
      }
      if (a.next == null) return 1;
      if (b.next == null) return -1;
      final byDate = a.next!.compareTo(b.next!);
      return byDate != 0 ? byDate : b.rule.amount.compareTo(a.rule.amount);
    });
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final media = MediaQuery.of(context);
    // Letak mengikuti bingkai 390 x 844 yang bilah statusnya 44; di HP lain
    // seluruhnya digeser selisihnya.
    final inset = (media.viewPadding.top - 44).clamp(0.0, double.infinity);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            width: media.size.width,
            height: media.size.height,
            child: const DuneBackdrop(scene: DuneScene.berulang),
          ),
          Padding(
            padding: EdgeInsets.only(top: inset),
            child: Obx(() {
              final state = controller.state.value;
              final rules = state.data ?? const <RecurringRule>[];
              final totals = RecurringTotals.monthly(rules);
              final entries = _entries(rules);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(title: title, onAdd: onAdd, tokens: tokens),
                  _Total(out: totals.out, tokens: tokens),
                  Expanded(
                    child: _Body(
                      state: state,
                      entries: entries,
                      income: totals.income,
                      onAdd: onAdd,
                      onEdit: onEdit,
                      onDelete: onDelete,
                      controller: controller,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onAdd,
    required this.tokens,
  });

  final String title;
  final VoidCallback onAdd;
  final DuneTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Judul di y 57, tombol 46 di y 49: baris 46 mulai di y 49.
      padding: const EdgeInsets.only(top: 49, left: 8, right: 20),
      child: SizedBox(
        height: 46,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Kembali'.tr,
              onPressed: Get.back,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: const Icon(DuneIcons.kembali, size: 22, color: _skyInk),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.title(context).copyWith(color: _skyInk),
                ),
              ),
            ),
            _AddButton(onTap: onAdd),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Tambah transaksi berulang'.tr,
    child: ExcludeSemantics(
      child: DunePress(
        onTap: () {
          AppHaptics.tick();
          onTap();
        },
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xCCFFFFFF)),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xE6FFFFFF), Color(0x99F1DFC4)],
            ),
          ),
          child: const Icon(DuneIcons.tambah, size: 22, color: _skyInk),
        ),
      ),
    ),
  );
}

class _Total extends StatelessWidget {
  const _Total({required this.out, required this.tokens});

  final int out;
  final DuneTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keterangan di y 118 (baris 46 berakhir di y 95), total di y 144.
      padding: const EdgeInsets.fromLTRB(24, 23, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 22,
            child: Text(
              'Tagihan tetap per bulan'.tr,
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w600,
                height: 22 / 14,
                color: _skyInk,
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 48,
            child: RollingText(
              formatIdr(out),
              style: DuneText.amount(context, size: 46, color: _skyInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.state,
    required this.entries,
    required this.income,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.controller,
  });

  final ResourceState<List<RecurringRule>> state;
  final List<_Entry> entries;

  /// Total masuk per bulan; tampil kecil di ruang gurun bila ada.
  final int income;
  final VoidCallback onAdd;
  final void Function(RecurringRule rule) onEdit;
  final Future<bool> Function(RecurringRule rule) onDelete;
  final RecurringController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    switch (state.status) {
      case ResourceStatus.idle:
      case ResourceStatus.loading:
        return const SizedBox.shrink();
      case ResourceStatus.error:
        return Center(
          child: DuneMessage(
            icon: DuneIcons.berulang,
            title: state.message ?? 'Gagal memuat transaksi berulang.'.tr,
          ),
        );
      case ResourceStatus.empty:
        return Center(
          child: DuneMessage(
            icon: DuneIcons.berulang,
            title:
                'Belum ada transaksi berulang. Tambahkan sewa, langganan, atau tagihan.'
                    .tr,
            action: DuneButton(
              label: 'Tambah transaksi berulang'.tr,
              icon: DuneIcons.tambah,
              onPressed: onAdd,
            ),
          ),
        );
      case ResourceStatus.success:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Dari bawah total (y 192) ke "Berikutnya" di y 392.
                  SizedBox(
                    height: 200,
                    child: income > 0
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(24, 2, 24, 0),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                '${'Masuk per bulan'.tr}  ${formatIdr(income)}',
                                style: DuneText.body(
                                  context,
                                  size: 13,
                                  weight: FontWeight.w600,
                                  color: _skyInk.withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                          )
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 9),
                    child: SizedBox(
                      height: 25,
                      child: Text(
                        'Berikutnya'.tr,
                        style: DuneText.body(
                          context,
                          size: 16,
                          weight: FontWeight.w700,
                          height: 25 / 16,
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < entries.length; i++)
                    Padding(
                      key: ValueKey('rule-${entries[i].rule.id}'),
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      child: DuneSwipeRow(
                        height: null,
                        confirmTitle: 'Hapus @name?'.trParams({
                          'name': entries[i].rule.name,
                        }),
                        onEdit: () => onEdit(entries[i].rule),
                        onDelete: () => onDelete(entries[i].rule),
                        child: _RuleRow(
                          entry: entries[i],
                          rank: i,
                          controller: controller,
                          onEdit: onEdit,
                          onDelete: onDelete,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 10 + bottom),
              child: Text(
                'Tercatat otomatis saat jatuh tempo.'.tr,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  height: 21 / 14,
                  color: tokens.textMuted,
                ),
              ),
            ),
          ],
        );
    }
  }
}

class _RuleRow extends StatefulWidget {
  const _RuleRow({
    required this.entry,
    required this.rank,
    required this.controller,
    required this.onEdit,
    required this.onDelete,
  });

  final _Entry entry;
  final int rank;
  final RecurringController controller;
  final void Function(RecurringRule rule) onEdit;
  final Future<bool> Function(RecurringRule rule) onDelete;

  @override
  State<_RuleRow> createState() => _RuleRowState();
}

class _RuleRowState extends State<_RuleRow> {
  bool _open = false;

  RecurringRule get _rule => widget.entry.rule;

  String _daysLabel() {
    if (widget.entry.next == null) return 'Dijeda'.tr;
    return switch (widget.entry.days) {
      0 => 'Hari ini'.tr,
      1 => 'Besok'.tr,
      final n => '@days hari lagi'.trParams({'days': '$n'}),
    };
  }

  static const _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  String _schedule() => switch (_rule.frequency) {
    RecurringFrequency.monthly => 'Bulanan · tiap tanggal @day'.trParams({
      'day': '${_rule.dayOfMonth ?? _rule.startDate.day}',
    }),
    RecurringFrequency.weekly => 'Mingguan · tiap @weekday'.trParams({
      'weekday': _weekdays[(_rule.weekday ?? _rule.startDate.weekday) - 1].tr,
    }),
    RecurringFrequency.yearly => 'Tahunan · tiap @date'.trParams({
      'date':
          '${_rule.startDate.day} ${AppLanguage.monthShort(_rule.startDate.month)}',
    }),
  };

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final first = widget.rank == 0 && widget.entry.next != null;
    final paused = widget.entry.next == null;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Fokus: makin jauh dari tagihan terdekat makin kecil dan redup. Tanpa
    // blur; pegas halus. Dijeda paling redup.
    final scale = paused ? 0.9 : (1 - 0.035 * widget.rank).clamp(0.82, 1.0);
    final opacity = paused ? 0.45 : (1 - 0.12 * widget.rank).clamp(0.45, 1.0);
    final accent = tokens.isDay
        ? const Color(0xFF7C3806)
        : const Color(0xFFFFC47C);
    final date = widget.entry.next ?? _rule.startDate;
    final amount = formatIdr(_rule.amount);

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 13, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 83),
        child: Row(
          children: [
            SizedBox(
              width: 54,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 33),
                    child: Text(
                      '${date.day}',
                      style: DuneText.body(
                        context,
                        size: 32,
                        weight: FontWeight.w600,
                        height: 33 / 32,
                        color: first ? accent : tokens.text,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 20),
                    child: Text(
                      AppLanguage.monthShort(date.month),
                      style: DuneText.body(
                        context,
                        size: 12.5,
                        weight: FontWeight.w400,
                        height: 20 / 12.5,
                        color: first ? accent : tokens.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _rule.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.body(
                      context,
                      size: 16,
                      weight: FontWeight.w600,
                      height: 26 / 16,
                    ),
                  ),
                  Text(
                    _daysLabel(),
                    style: DuneText.body(
                      context,
                      size: 13,
                      weight: FontWeight.w400,
                      height: 21 / 13,
                      color: first ? accent : tokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              _rule.type == RecurringType.income ? '+ $amount' : amount,
              style: DuneText.body(
                context,
                size: 15,
                weight: FontWeight.w600,
                height: 24 / 15,
                color: _rule.type == RecurringType.income
                    ? tokens.earn
                    : tokens.text,
              ),
            ),
          ],
        ),
      ),
    );

    final detail = DuneFold(
      open: _open,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      children: _Detail.items(
        context,
        schedule: _schedule(),
        active: _rule.isActive,
        onActive: (v) => widget.controller.setActive(_rule.id!, v),
        onEdit: () => widget.onEdit(_rule),
        onDelete: () => widget.onDelete(_rule),
      ),
    );

    final row = Semantics(
      button: true,
      expanded: _open,
      label: '${_rule.name}, $amount, ${_daysLabel()}',
      child: ExcludeSemantics(
        excluding: false,
        child: DunePress(
          onTap: () {
            AppHaptics.sel();
            setState(() => _open = !_open);
          },
          child: Column(children: [content, detail]),
        ),
      ),
    );

    return DuneSpringBuilder(
      target: scale,
      spring: DuneSprings.halus,
      builder: (context, s, child) => Transform.scale(
        scale: s,
        child: AnimatedOpacity(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 240),
          opacity: opacity,
          child: child,
        ),
      ),
      child: first || _open
          ? DunePanel(padding: EdgeInsets.zero, radius: 22, child: row)
          : row,
    );
  }
}

/// Isi rincian satu aturan, satu per satu untuk [DuneFold].
abstract final class _Detail {
  static List<Widget> items(
    BuildContext context, {
    required String schedule,
    required bool active,
    required ValueChanged<bool> onActive,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final tokens = DuneTokens.of(context);
    return [
      Text(
        schedule,
        style: DuneText.body(
          context,
          size: 13,
          weight: FontWeight.w400,
          color: tokens.textSoft,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: Text(
              'Aktif'.tr,
              style: DuneText.body(context, size: 14, weight: FontWeight.w600),
            ),
          ),
          AppSwitch(value: active, onChanged: onActive),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: DuneButton(
              label: 'Edit'.tr,
              kind: DuneButtonKind.ghost,
              onPressed: onEdit,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DuneButton(
              label: 'Hapus'.tr,
              kind: DuneButtonKind.danger,
              onPressed: onDelete,
            ),
          ),
        ],
      ),
    ];
  }
}
