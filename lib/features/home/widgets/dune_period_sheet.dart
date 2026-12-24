import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_date_picker.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_drag_sheet.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_ring_chip.dart';
import '../../../core/widgets/dune/dune_round_button.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import 'period_picker_sheet.dart';

/// Lembar Pilih periode bertema Dune (L25): enam ubin dua kolom dengan
/// tanggalnya, lalu rentang kustom. Pilihan baru baru berlaku setelah
/// Terapkan. Lembar mulai di y 262 dan bisa ditarik turun.
Future<void> showDunePeriodSheet(BuildContext context, PeriodSource source) =>
    showDuneDragSheet<void>(
      context,
      scene: DuneScene.lembarSenja,
      startY: 262,
      builder: (_) => _PeriodSheet(source: source),
    );

class _PeriodSheet extends StatefulWidget {
  const _PeriodSheet({required this.source});

  final PeriodSource source;

  @override
  State<_PeriodSheet> createState() => _PeriodSheetState();
}

class _PeriodSheetState extends State<_PeriodSheet> {
  late DateTime _start = widget.source.range.start;
  late DateTime _end = widget.source.range.end;
  late DateRangePreset _selected = widget.source.preset;

  static const _presets = [
    DateRangePreset.today,
    DateRangePreset.week,
    DateRangePreset.currentMonth,
    DateRangePreset.month,
    DateRangePreset.threeMonths,
    DateRangePreset.yearToDate,
  ];

  String _title(DateRangePreset preset) => switch (preset) {
    DateRangePreset.today => 'Hari ini'.tr,
    DateRangePreset.week => '1 Minggu'.tr,
    DateRangePreset.currentMonth => 'Bulan ini'.tr,
    DateRangePreset.month => '1 Bulan'.tr,
    DateRangePreset.threeMonths => '3 Bulan'.tr,
    DateRangePreset.yearToDate => 'Tahun ini'.tr,
    _ => '',
  };

  /// "19 Des" untuk satu hari, "13 – 19 Des" untuk rentang dalam bulan yang
  /// sama, "20 Nov – 19 Des" bila bulannya berbeda.
  String _span(DateRange range) {
    String short(DateTime d) => DateLabel.shortDay(d);
    if (range.start == range.end) return short(range.end);
    if (range.start.month == range.end.month &&
        range.start.year == range.end.year) {
      return '${range.start.day} – ${short(range.end)}';
    }
    return '${short(range.start)} – ${short(range.end)}';
  }

  void _select(DateRangePreset preset) {
    final range = DateRange.fromPreset(preset);
    AppHaptics.sel();
    setState(() {
      _selected = preset;
      _start = range.start;
      _end = range.end;
    });
  }

  Future<void> _pick({required bool editEnd}) async {
    final now = DateTime.now();
    final picked = await showAppDateRangePicker(
      context,
      initialRange: DateTimeRange(start: _start, end: _end),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      editEnd: editEnd,
    );
    if (picked != null && mounted) {
      setState(() {
        _selected = DateRangePreset.custom;
        _start = picked.start;
        _end = picked.end;
      });
    }
  }

  Future<void> _apply() async {
    final source = widget.source;
    Navigator.of(context).pop();
    if (_selected == DateRangePreset.custom) {
      await source.applyRange(DateRange.history(start: _start, end: _end));
    } else {
      await source.applyPreset(_selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DuneSheetBody(
      padding: const EdgeInsets.fromLTRB(20, 3, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 46,
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Pilih periode'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.title(context, size: 22),
                    ),
                  ),
                ),
                DuneRoundButton(
                  icon: DuneIcons.tutup,
                  label: 'Tutup'.tr,
                  iconSize: 20,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var row = 0; row < 3; row++) ...[
            if (row > 0) const SizedBox(height: 10),
            Row(
              children: [
                for (var col = 0; col < 2; col++) ...[
                  if (col > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _Tile(
                      title: _title(_presets[row * 2 + col]),
                      subtitle: _span(
                        DateRange.fromPreset(_presets[row * 2 + col]),
                      ),
                      selected: _selected == _presets[row * 2 + col],
                      onTap: () => _select(_presets[row * 2 + col]),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 22),
          Semantics(
            header: true,
            child: Text(
              'Rentang kustom'.tr,
              style: DuneText.body(
                context,
                size: 13.5,
                weight: FontWeight.w700,
                color: tokens.textSoft,
                height: 1.55,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DateBox(
                  label: 'Mulai'.tr,
                  value: DateLabel.day(_start),
                  onTap: () => _pick(editEnd: false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateBox(
                  label: 'Selesai'.tr,
                  value: DateLabel.day(_end),
                  onTap: () => _pick(editEnd: true),
                ),
              ),
            ],
          ),
          const Spacer(),
          DuneButton(label: 'Terapkan'.tr, onPressed: _apply),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final glow = tokens.isDay
        ? Color.lerp(tokens.accent, const Color(0xFF000000), 0.2)!
        : Color.lerp(tokens.accent, const Color(0xFFFFFFFF), 0.3)!;
    return Semantics(
      button: true,
      selected: selected,
      child: DunePress(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: DuneRingFrame(
            on: selected,
            radius: 22,
            color: glow,
            child: Container(
              height: 74,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: selected ? glow.withValues(alpha: 0.17) : tokens.panelTop,
                border: selected
                    ? null
                    : Border.all(
                        color: tokens.isDay
                            ? tokens.controlRim.withValues(alpha: 0.14)
                            : tokens.panelRim.withValues(alpha: 0.12),
                      ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    style: DuneText.body(
                      context,
                      size: 16,
                      weight: FontWeight.w700,
                      color: selected ? glow : tokens.text,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.body(
                      context,
                      size: 13,
                      weight: FontWeight.w400,
                      color: tokens.textSoft,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: '$label $value',
      excludeSemantics: true,
      child: DunePress(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: tokens.panelTop,
              border: Border.all(
                color: tokens.isDay
                    ? tokens.controlRim.withValues(alpha: 0.14)
                    : tokens.panelRim.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: DuneText.body(
                    context,
                    size: 12.5,
                    weight: FontWeight.w400,
                    color: tokens.textMuted,
                    height: 1.5,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(
                    context,
                    size: 15.5,
                    weight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
