import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/skin.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/date_range.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_date_picker.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import 'dune_period_sheet.dart';

/// Sumber dan tujuan pilihan periode, supaya satu lembar dipakai Beranda dan
/// Transaksi: rentang yang sedang berlaku, preset yang cocok, dan cara
/// menerapkan pilihan baru.
class PeriodSource {
  const PeriodSource({
    required this.range,
    required this.preset,
    required this.applyPreset,
    required this.applyRange,
  });

  /// Dari pengendali Beranda.
  factory PeriodSource.dashboard(DashboardController controller) =>
      PeriodSource(
        range: controller.range.value,
        preset: controller.preset.value,
        applyPreset: controller.setPreset,
        applyRange: controller.setRange,
      );

  /// Dari satu rentang (null = belum dibatasi): preset yang cocok ditandai.
  /// [apply] menerima rentang baru untuk semua pilihan.
  factory PeriodSource.range({
    required DateRange? range,
    required Future<void> Function(DateRange) apply,
  }) {
    var preset = DateRangePreset.custom;
    if (range != null) {
      for (final candidate in _presetOrder) {
        final other = DateRange.fromPreset(candidate);
        if (other.start == range.start && other.end == range.end) {
          preset = candidate;
          break;
        }
      }
    }
    return PeriodSource(
      range: range ?? DateRange.fromPreset(DateRangePreset.currentMonth),
      preset: range == null ? DateRangePreset.currentMonth : preset,
      applyPreset: (value) => apply(DateRange.fromPreset(value)),
      applyRange: apply,
    );
  }

  final DateRange range;
  final DateRangePreset preset;
  final Future<void> Function(DateRangePreset) applyPreset;
  final Future<void> Function(DateRange) applyRange;

  static const _presetOrder = [
    DateRangePreset.today,
    DateRangePreset.week,
    DateRangePreset.currentMonth,
    DateRangePreset.month,
    DateRangePreset.threeMonths,
    DateRangePreset.yearToDate,
  ];
}

/// Lembar pilihan periode Beranda:
/// - Preset periode: Hari ini, 1 Minggu, Bulan ini, 1 Bulan, 3 Bulan, Tahun ini
/// - Rentang kustom: Mulai dan Selesai lewat kalender rentang
/// - Pilihan baru diterapkan ke Beranda hanya lewat tombol Terapkan, jadi
///   pengguna bisa mencoba beberapa pilihan dulu.
class PeriodPickerSheet extends StatefulWidget {
  const PeriodPickerSheet({super.key, required this.source});

  final PeriodSource source;

  static Future<void> show(
    BuildContext context,
    DashboardController controller,
  ) => showFor(context, PeriodSource.dashboard(controller));

  /// Membuka lembar untuk [source]: lembar Dune di tema Dune, lembar kertas
  /// di klasik.
  static Future<void> showFor(BuildContext context, PeriodSource source) {
    if (DuneTokens.maybeOf(context) != null) {
      return showDunePeriodSheet(context, source);
    }
    return showSkinSheet<void>(
      context,
      (_) => PeriodPickerSheet(source: source),
    );
  }

  @override
  State<PeriodPickerSheet> createState() => _PeriodPickerSheetState();
}

class _PeriodPickerSheetState extends State<PeriodPickerSheet> {
  late DateTime _customStart;
  late DateTime _customEnd;

  /// Pilihan yang belum diterapkan; [DateRangePreset.custom] = rentang kustom.
  late DateRangePreset _selected;

  static List<(DateRangePreset, String)> get _presets => [
    (DateRangePreset.today, 'Hari ini'.tr),
    (DateRangePreset.week, '1 Minggu'.tr),
    (DateRangePreset.currentMonth, 'Bulan ini'.tr),
    (DateRangePreset.month, '1 Bulan'.tr),
    (DateRangePreset.threeMonths, '3 Bulan'.tr),
    (DateRangePreset.yearToDate, 'Tahun ini'.tr),
  ];

  @override
  void initState() {
    super.initState();
    final current = widget.source.range;
    _customStart = current.start;
    _customEnd = current.end;
    _selected = widget.source.preset;
  }

  String _formatDate(DateTime date) => DateLabel.day(date);

  String _presetSubtitle(DateRangePreset preset) {
    final range = DateRange.fromPreset(preset);
    if (preset == DateRangePreset.today) {
      return _formatDate(range.end);
    }
    return DateLabel.range(range);
  }

  /// Hanya menandai pilihan; tanggal Mulai/Selesai ikut menampilkan
  /// rentangnya. Beranda berubah setelah Terapkan.
  void _selectPreset(DateRangePreset preset) {
    final range = DateRange.fromPreset(preset);
    setState(() {
      _selected = preset;
      _customStart = range.start;
      _customEnd = range.end;
    });
  }

  /// Membuka kalender rentang (B); [editEnd] mengaktifkan kolom "Sampai".
  Future<void> _pickRange({required bool editEnd}) async {
    final now = DateTime.now();
    final picked = await showAppDateRangePicker(
      context,
      initialRange: DateTimeRange(start: _customStart, end: _customEnd),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      editEnd: editEnd,
    );
    if (picked != null) {
      setState(() {
        _selected = DateRangePreset.custom;
        _customStart = picked.start;
        _customEnd = picked.end;
      });
    }
  }

  Future<void> _apply() async {
    Navigator.of(context).pop();
    if (_selected == DateRangePreset.custom) {
      await widget.source.applyRange(
        DateRange.history(start: _customStart, end: _customEnd),
      );
    } else {
      await widget.source.applyPreset(_selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPreset = _selected;
    final skin = Skin.of(context);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PILIH PERIODE'.tr,
              style: skin.mono(
                context,
                size: 11.5,
                weight: FontWeight.w700,
                color: skin.mut,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < _presets.length; i++) ...[
              _buildPresetTile(
                preset: _presets[i].$1,
                title: _presets[i].$2,
                subtitle: _presetSubtitle(_presets[i].$1),
                isSelected: selectedPreset == _presets[i].$1,
              ),
              if (i < _presets.length - 1 &&
                  selectedPreset != _presets[i].$1 &&
                  selectedPreset != _presets[i + 1].$1)
                Divider(height: 1, thickness: 1, color: skin.line2),
            ],
            const SizedBox(height: 22),
            Text(
              'RENTANG KUSTOM'.tr,
              style: skin.mono(
                context,
                size: 11.5,
                weight: FontWeight.w700,
                color: skin.mut,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DateBox(
                    label: 'Mulai'.tr,
                    value: _formatDate(_customStart),
                    onTap: () => _pickRange(editEnd: false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateBox(
                    label: 'Selesai'.tr,
                    value: _formatDate(_customEnd),
                    onTap: () => _pickRange(editEnd: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppButton(label: 'Terapkan'.tr, onPressed: _apply),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetTile({
    required DateRangePreset preset,
    required String title,
    required String subtitle,
    required bool isSelected,
  }) {
    final skin = Skin.of(context);
    return InkWell(
      onTap: () => _selectPreset(preset),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? skin.pick : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: skin.body(
                      context,
                      size: 14,
                      weight: FontWeight.w700,
                      color: isSelected ? skin.onInk : skin.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: skin.mono(
                      context,
                      size: 11.5,
                      color: isSelected
                          ? skin.onInk.withValues(alpha: 0.75)
                          : skin.ink2,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(LucideIcons.check, color: skin.onInk, size: 20),
          ],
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
    final skin = Skin.of(context);
    return Material(
      color: skin.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: skin.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: skin.body(context, size: 11, color: skin.mut)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: skin.mono(
                    context,
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: skin.ink,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
