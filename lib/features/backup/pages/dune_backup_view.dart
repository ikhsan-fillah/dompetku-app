import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_draw_chip.dart';
import '../../../core/widgets/dune/dune_frames.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_progress.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_slide_confirm.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/database/database_constants.dart';
import '../controllers/backup_controller.dart';
import '../services/excel_export.dart';

/// Isi halaman Cadangan data bergaya Dune (L57): bejana air di kanan, waktu
/// cadangan terakhir 34 px, tombol "Cadangkan sekarang" yang menjadi cincin lalu
/// centang dan terbang ke baris "Cadangan terakhir" (`pulang`), serta dua aksi:
/// pulihkan (geser untuk konfirmasi) dan ekspor Excel (garis bergelombang).
///
/// Posisi mengikuti bingkai 390 x 844 dengan judul halaman di y 57; isi mulai
/// di y 100.
class DuneBackupView extends StatefulWidget {
  const DuneBackupView({
    super.key,
    required this.controller,
    required this.onBackup,
    required this.onRestore,
    required this.onExport,
  });

  final BackupController controller;

  /// Membuat cadangan; galatnya sudah ditampilkan pemanggil.
  final Future<bool> Function() onBackup;
  final Future<void> Function() onRestore;
  final Future<void> Function() onExport;

  @override
  State<DuneBackupView> createState() => _DuneBackupViewState();
}

class _DuneBackupViewState extends State<DuneBackupView> {
  final _buttonKey = GlobalKey(debugLabel: 'backup-button');
  final _lastKey = GlobalKey(debugLabel: 'backup-last-row');

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final controller = widget.controller;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 40),
      child: SizedBox(
        height: 560,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 226,
              top: 12,
              width: 152,
              child: DuneFrames.vessel(
                value: 1,
                width: 152,
                semanticLabel: null,
              ),
            ),
            Positioned(
              left: 24,
              top: 68,
              width: 210,
              child: Obx(() {
                final at = controller.lastBackupAt.value;
                final time = at == null
                    ? 'Belum pernah'.tr
                    : '${DateLabel.relativeDay(at)}, ${_time(at)}';
                final count = controller.countOf(DatabaseTables.transactions);
                return Column(
                  key: _lastKey,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cadangan terakhir'.tr,
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w400,
                        color: tokens.textSoft,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      time,
                      key: const Key('backup-last'),
                      style: DuneText.title(
                        context,
                        size: 34,
                      ).copyWith(height: 1.07),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 150,
                      child: Text(
                        'Berisi @count transaksi. Simpan ke Drive lewat menu bagikan.'
                            .trParams({'count': formatIdrPlain(count)}),
                        key: const Key('backup-summary'),
                        style: DuneText.body(
                          context,
                          size: 14,
                          weight: FontWeight.w400,
                          color: tokens.textSoft,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 312,
              child: _BackupButton(
                key: _buttonKey,
                busy: controller.busy,
                onBackup: widget.onBackup,
                flyTo: _lastKey,
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 382,
              child: DunePanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _ActionRow(
                      key: const Key('backup-restore'),
                      icon: DuneIcons.pulihkan,
                      title: 'Pulihkan dari cadangan'.tr,
                      subtitle: 'Mengganti semua data di ponsel ini'.tr,
                      onTap: widget.onRestore,
                      busy: controller.busy,
                    ),
                    Divider(height: 1, thickness: 1, color: tokens.panelRim),
                    _ActionRow(
                      key: const Key('backup-export'),
                      icon: DuneIcons.unduh,
                      title: 'Ekspor ke Excel'.tr,
                      subtitle: 'Untuk dibaca, tidak bisa dipulihkan'.tr,
                      onTap: widget.onExport,
                      busy: controller.busy,
                      wave: true,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 546,
              child: Text(
                'Cadangan dari versi app yang lebih baru tidak bisa dipulihkan di versi ini, supaya data tidak rusak.'
                    .tr,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  color: tokens.textMuted,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _time(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}.'
      '${value.minute.toString().padLeft(2, '0')}';
}

/// Tombol air 358 x 52. Saat jalan ia mengecil jadi bulatan 52 berisi cincin,
/// lalu centang; setelah itu bulatan terbang ke baris "Cadangan terakhir"
/// dan tombol melebar lagi.
class _BackupButton extends StatefulWidget {
  const _BackupButton({
    super.key,
    required this.busy,
    required this.onBackup,
    required this.flyTo,
  });

  final RxBool busy;
  final Future<bool> Function() onBackup;
  final GlobalKey flyTo;

  @override
  State<_BackupButton> createState() => _BackupButtonState();
}

enum _Phase { idle, working, done }

class _BackupButtonState extends State<_BackupButton> {
  static const _ink = Color(0xFF06202F);
  static const _water = [Color(0xFFB5E2FB), Color(0xFF6FBDEB)];

  final _bubbleKey = GlobalKey();
  _Phase _phase = _Phase.idle;
  bool _flying = false;

  Future<void> _run() async {
    if (_phase != _Phase.idle || widget.busy.value) return;
    AppHaptics.tick();
    setState(() => _phase = _Phase.working);
    final ok = await widget.onBackup();
    if (!mounted) return;
    if (!ok) {
      setState(() => _phase = _Phase.idle);
      return;
    }
    setState(() => _phase = _Phase.done);
    final reduce = MediaQuery.disableAnimationsOf(context);
    await Future<void>.delayed(Duration(milliseconds: reduce ? 400 : 650));
    if (!mounted) return;
    setState(() => _flying = true);
    await duneFlyProcess(
      context,
      from: _bubbleKey,
      to: widget.flyTo,
      child: const _Bubble(done: true),
    );
    if (!mounted) return;
    setState(() {
      _flying = false;
      _phase = _Phase.idle;
    });
  }

  @override
  Widget build(BuildContext context) {
    final compact = _phase != _Phase.idle;
    return Semantics(
      button: true,
      label: 'Cadangkan sekarang'.tr,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) => DuneSpringBuilder(
          target: compact ? 0 : 1,
          spring: DuneSprings.halus,
          builder: (context, v, _) {
            final width = 52 + (box.maxWidth - 52) * v.clamp(0.0, 1.2);
            return Center(
              child: SizedBox(
                width: width.clamp(52.0, box.maxWidth + 8),
                height: 52,
                child: Opacity(
                  opacity: _flying ? 0 : 1,
                  child: DunePress(
                    enabled: !compact,
                    child: DecoratedBox(
                      decoration: const ShapeDecoration(
                        shape: StadiumBorder(),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: _water,
                        ),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          key: const Key('backup-create'),
                          customBorder: const StadiumBorder(),
                          onTap: compact ? null : _run,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: v.clamp(0.0, 1.0) > 0.6
                                    ? (v - 0.6) / 0.4
                                    : 0,
                                child: OverflowBox(
                                  maxWidth: box.maxWidth,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        DuneIcons.cadangan,
                                        size: 20,
                                        color: _ink,
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          'Cadangkan sekarang'.tr,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: DuneText.body(
                                            context,
                                            size: 15,
                                            weight: FontWeight.w700,
                                            color: _ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: v < 0.4 ? 1 - v / 0.4 : 0,
                                // Gelembung hanya dibangun saat dipakai, supaya
                                // cincin putarnya tidak berputar tanpa terlihat.
                                child: compact || v < 0.4
                                    ? KeyedSubtree(
                                        key: _bubbleKey,
                                        child: _Bubble(
                                          done: _phase == _Phase.done,
                                        ),
                                      )
                                    : const SizedBox(width: 52, height: 52),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    alignment: Alignment.center,
    decoration: const ShapeDecoration(
      shape: CircleBorder(),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFB5E2FB), Color(0xFF6FBDEB)],
      ),
    ),
    child: DuneProgressRing(color: const Color(0xFF06202F), done: done),
  );
}

/// Baris aksi di panel: ikon, judul, keterangan, dan panah. Bila [wave] ada,
/// keterangannya diganti garis bergelombang selama [onTap] berjalan.
class _ActionRow extends StatefulWidget {
  const _ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.busy,
    this.wave = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Future<void> Function() onTap;
  final RxBool busy;
  final bool wave;

  @override
  State<_ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends State<_ActionRow> {
  bool _running = false;
  bool _settled = false;

  Future<void> _tap() async {
    if (widget.busy.value || _running) return;
    AppHaptics.tick();
    setState(() {
      _running = widget.wave;
      _settled = false;
    });
    try {
      await widget.onTap();
    } finally {
      if (mounted && widget.wave) {
        setState(() {
          _running = false;
          _settled = true;
        });
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (mounted) setState(() => _settled = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final showWave = widget.wave && (_running || _settled);
    return Semantics(
      button: true,
      label: '${widget.title}. ${widget.subtitle}',
      excludeSemantics: true,
      child: DunePress(
        pressedScale: 0.98,
        child: InkWell(
          onTap: _tap,
          child: SizedBox(
            height: 73,
            child: Row(
              children: [
                const SizedBox(width: 20),
                SizedBox(
                  width: 32,
                  child: Icon(widget.icon, size: 22, color: tokens.accent),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        style: DuneText.body(
                          context,
                          size: 15,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      SizedBox(
                        height: 19,
                        child: showWave
                            ? DuneWave(
                                active: _running,
                                color: tokens.accent,
                                height: 19,
                              )
                            : Text(
                                widget.subtitle,
                                maxLines: 1,
                                style: DuneText.body(
                                  context,
                                  size: 12.5,
                                  weight: FontWeight.w400,
                                  color: tokens.textMuted,
                                  height: 1.5,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                Icon(DuneIcons.kanan, size: 16, color: tokens.textMuted),
                const SizedBox(width: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lembar konfirmasi pulihkan (W21 `geser`): ringkasan isi cadangan dan
/// pegangan yang digeser ke kanan. Mengembalikan true bila dikonfirmasi.
/// Lewat TalkBack, ketuk dua kali pada pegangan sudah cukup.
Future<bool> confirmDuneRestore(
  BuildContext context, {
  required String when,
  required String summary,
}) async {
  final result = await showDuneSheet<bool>(
    context,
    title: 'Pulihkan cadangan ini?'.tr,
    builder: (sheetContext) {
      final tokens = DuneTokens.of(sheetContext);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cadangan @date berisi @summary. Semua data di HP ini akan diganti.'
                .trParams({'date': when, 'summary': summary}),
            style: DuneText.body(sheetContext, size: 14, color: tokens.textSoft),
          ),
          const SizedBox(height: 20),
          DuneSlideConfirm(
            label: 'Geser untuk mengganti data'.tr,
            reducedLabel: 'Ketuk dua kali untuk mengganti data'.tr,
            onConfirmed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: 12),
          DuneButton(
            label: 'Batal'.tr,
            kind: DuneButtonKind.ghost,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      );
    },
  );
  return result == true;
}

/// Lembar pilihan rentang ekspor Excel; null bila dibatalkan.
Future<ExportPeriod?> pickDuneExportPeriod(
  BuildContext context,
  BackupController controller,
) => showDuneSheet<ExportPeriod>(
  context,
  title: 'Ekspor ke Excel'.tr,
  builder: (sheetContext) {
    final tokens = DuneTokens.of(sheetContext);
    String label(ExportPeriod value) => switch (value) {
      ExportPeriod.thisMonth => 'Bulan ini'.tr,
      ExportPeriod.threeMonths => '3 bulan'.tr,
      ExportPeriod.all => 'Semua'.tr,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pilih rentang transaksi. Berkas dibagikan lewat menu bagikan Android.'
              .tr,
          style: DuneText.body(sheetContext, size: 14, color: tokens.textSoft),
        ),
        const SizedBox(height: 16),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in ExportPeriod.values)
                DuneDrawChip(
                  key: Key('period-${value.name}'),
                  label: label(value),
                  selected: controller.period.value == value,
                  onTap: () => controller.period.value = value,
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        DuneButton(
          label: 'Bagikan file .xlsx'.tr,
          icon: DuneIcons.bagikan,
          kind: DuneButtonKind.water,
          onPressed: () => Navigator.of(sheetContext).pop(controller.period.value),
        ),
      ],
    );
  },
);
