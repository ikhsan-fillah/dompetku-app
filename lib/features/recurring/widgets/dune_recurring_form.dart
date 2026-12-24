import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/lift_segmented.dart';
import '../../../core/widgets/motion.dart';
import '../../category/models/category_model.dart';
import '../models/recurring_rule.dart';

/// Latar lembar Berulang baru: gurun siang 470 lebar di x -40, y -60.
const duneRecurringFormScene = DuneScene(
  art: DuneArt.desertDay,
  width: 470,
  dx: -40,
  dy: -60,
  stops: [0.0, 0.5],
  alphas: [0.0, 0.2],
  tintRgb: [255, 240, 214],
);

/// Isi lembar Transaksi berulang baru untuk tema Dune: lensa jenis, nominal
/// besar yang bergulir, nama, kategori, tombol frekuensi yang saling mendesak,
/// lensa "Saat tanggalnya tiba", dan kotak pengingat dengan roda jam 3D.
/// Keadaan dipegang lembar pemanggil; tema klasik memakai logika yang sama.
class DuneRecurringForm extends StatelessWidget {
  const DuneRecurringForm({
    super.key,
    required this.title,
    required this.saveLabel,
    required this.type,
    required this.onType,
    required this.amountController,
    required this.onAmount,
    required this.nameController,
    required this.categories,
    required this.categoryId,
    required this.onCategory,
    required this.frequency,
    required this.onFrequency,
    required this.startDate,
    required this.onPickDate,
    required this.mode,
    required this.onMode,
    required this.remindDaysBefore,
    required this.onRemind,
    required this.reminderMinutes,
    required this.onMinutes,
    required this.permissionDenied,
    required this.error,
    required this.saving,
    required this.onSave,
    required this.onClose,
  });

  final String title;
  final String saveLabel;
  final RecurringType type;
  final ValueChanged<RecurringType> onType;
  final TextEditingController amountController;
  final ValueChanged<String> onAmount;
  final TextEditingController nameController;
  final List<CategoryModel> categories;
  final int? categoryId;
  final ValueChanged<int> onCategory;
  final RecurringFrequency frequency;
  final ValueChanged<RecurringFrequency> onFrequency;
  final DateTime startDate;
  final VoidCallback onPickDate;
  final RecurringMode mode;
  final ValueChanged<RecurringMode> onMode;

  /// null mati, 0 hari itu, 1 sehari sebelum.
  final int? remindDaysBefore;
  final ValueChanged<int?> onRemind;
  final int reminderMinutes;
  final ValueChanged<int> onMinutes;

  /// Izin notifikasi ditolak: sakelar tetap mati dan penjelasan tampil.
  final bool permissionDenied;
  final String? error;
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final media = MediaQuery.of(context);
    final inset = (media.viewPadding.top - 44).clamp(0.0, double.infinity);
    final surfaceColor = tokens.isDay
        ? tokens.background
        : Color.alphaBlend(tokens.glassTop, tokens.background);
    return Padding(
      padding: EdgeInsets.only(top: 50 + inset, bottom: media.viewInsets.bottom),
      child: DuneSheetSurface(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 108),
              child: _content(context, tokens),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      surfaceColor.withValues(alpha: 0),
                      surfaceColor.withValues(alpha: 0.92),
                    ],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    24,
                    20,
                    24 + media.padding.bottom,
                  ),
                  child: DuneButton(
                    label: saveLabel,
                    icon: DuneIcons.centang,
                    loading: saving,
                    onPressed: onSave,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, DuneTokens tokens, String text) =>
      SizedBox(
        height: 21,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DuneText.body(
            context,
            size: 13.5,
            weight: FontWeight.w700,
            height: 21 / 13.5,
            color: tokens.textSoft,
          ),
        ),
      );

  Widget _content(BuildContext context, DuneTokens tokens) {
    final thumb = tokens.isDay ? const Color(0xF2FFFFFF) : tokens.glassTop;
    LiftSegmented<T> lens<T>({
      required List<LiftSegment<T>> segments,
      required T selected,
      required ValueChanged<T> onChanged,
    }) => LiftSegmented<T>(
      selected: selected,
      onChanged: onChanged,
      padding: 4,
      containerRadius: 25,
      containerBorderColor: tokens.panelRim,
      thumbRadius: 21,
      thumbBorderColor: tokens.panelRim,
      minHeight: 42,
      verticalPadding: 0,
      labelSize: 14,
      activeLabelColor: tokens.text,
      inactiveLabelColor: tokens.textSoft,
      activeWeight: FontWeight.w800,
      inactiveWeight: FontWeight.w600,
      segments: segments,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 3, 20, 0),
          child: SizedBox(
            height: 46,
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.title(context, size: 22),
                    ),
                  ),
                ),
                _CloseButton(onTap: onClose),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: lens<RecurringType>(
            selected: type,
            onChanged: onType,
            segments: [
              LiftSegment(
                value: RecurringType.expense,
                label: 'Pengeluaran'.tr,
                color: thumb,
              ),
              LiftSegment(
                value: RecurringType.income,
                label: 'Pemasukan'.tr,
                color: thumb,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _AmountField(
            controller: amountController,
            onChanged: onAmount,
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _NameField(controller: nameController),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _label(context, tokens, 'Kategori'.tr),
        ),
        const SizedBox(height: 14),
        _CategoryRow(
          categories: categories,
          selected: categoryId,
          onSelect: onCategory,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 44,
            child: LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  Expanded(
                    child: _label(context, tokens, 'Berulang setiap'.tr),
                  ),
                  // Tanggal mulai boleh selebar yang ia butuhkan, tetapi
                  // paling banyak dua pertiga baris (teks besar, layar sempit).
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.66),
                    child: _StartDate(date: startDate, onTap: onPickDate),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 0),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _FrequencyRow(selected: frequency, onChanged: onFrequency),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _label(context, tokens, 'Saat tanggalnya tiba'.tr),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: lens<RecurringMode>(
            selected: mode,
            onChanged: onMode,
            segments: [
              LiftSegment(
                value: RecurringMode.ask,
                label: 'Tanya dulu'.tr,
                color: thumb,
              ),
              LiftSegment(
                value: RecurringMode.auto,
                label: 'Catat otomatis'.tr,
                color: thumb,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ReminderPanel(
            daysBefore: remindDaysBefore,
            onChanged: onRemind,
            minutes: reminderMinutes,
            onMinutes: onMinutes,
            permissionDenied: permissionDenied,
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error!,
                style: DuneText.body(
                  context,
                  size: 12.5,
                  weight: FontWeight.w600,
                  color: tokens.danger,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: 'Tutup'.tr,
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
              border: Border.all(color: tokens.controlRim),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: tokens.isDay
                    ? [tokens.glassTop, tokens.panelBottom]
                    : const [Color(0x991F120B), Color(0x99120A06)],
              ),
            ),
            child: Icon(DuneIcons.tutup, size: 20, color: tokens.text),
          ),
        ),
      ),
    );
  }
}

/// Nominal besar di tengah: isian angka tak terlihat di bawah angka yang
/// bergulir per digit (titik ribuan ikut bergeser saat mengetik).
class _AmountField extends StatelessWidget {
  const _AmountField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: 68,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Semantics(
              label: 'Jumlah (Rp), contoh: 55000'.tr,
              textField: true,
              child: TextField(
                key: const Key('amount'),
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(9),
                ],
                showCursor: false,
                enableInteractiveSelection: false,
                style: const TextStyle(color: Colors.transparent),
                decoration: const InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: onChanged,
              ),
            ),
          ),
          IgnorePointer(
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final digits = value.text.replaceAll(RegExp(r'[^0-9]'), '');
                final amount = int.tryParse(digits) ?? 0;
                return RollingText(
                  formatIdr(amount),
                  style: DuneText.amount(
                    context,
                    size: 40,
                    color: amount == 0 ? tokens.textMuted : tokens.text,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Container(
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: tokens.text.withValues(alpha: tokens.isDay ? 0.06 : 0.1),
        border: Border.all(color: tokens.controlRim),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 16,
            top: 16,
            child: Icon(DuneIcons.ubah, size: 22, color: tokens.textMuted),
          ),
          Positioned(
            left: 47,
            right: 16,
            top: 6,
            height: 19,
            child: Text(
              'Nama'.tr,
              style: DuneText.body(
                context,
                size: 12,
                weight: FontWeight.w400,
                color: tokens.textMuted,
              ),
            ),
          ),
          Positioned(
            left: 47,
            right: 16,
            top: 24,
            height: 24,
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.next,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: tokens.accent,
              style: DuneText.body(
                context,
                size: 15.5,
                weight: FontWeight.w600,
                height: 24 / 15.5,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Nama, contoh: Spotify'.tr,
                hintStyle: DuneText.body(
                  context,
                  size: 15.5,
                  weight: FontWeight.w400,
                  height: 24 / 15.5,
                  color: tokens.textMuted.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kategori sebagai lingkaran 50 dengan nama di bawahnya; yang terpilih
/// bergaris warna kategori. Digeser mendatar bila lebih dari lima.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  final List<CategoryModel> categories;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    if (categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Text(
          'Belum ada kategori untuk jenis ini.'.tr,
          style: DuneText.body(
            context,
            size: 13,
            weight: FontWeight.w400,
            color: tokens.textMuted,
          ),
        ),
      );
    }
    // Nama kategori mengikuti ukuran teks; tinggi barisnya ikut membesar.
    final label = MediaQuery.textScalerOf(context).scale(19);
    return SizedBox(
      height: 57 + label.ceilToDouble(),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (context, i) {
          final category = categories[i];
          final color = DuneCategory.color(tokens, category.colorValue);
          final isSelected = category.id == selected;
          return Semantics(
            button: true,
            selected: isSelected,
            label: category.displayName,
            child: ExcludeSemantics(
              child: DunePress(
                onTap: () {
                  if (!isSelected) AppHaptics.sel();
                  onSelect(category.id!);
                },
                child: SizedBox(
                  width: 74,
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration:
                            MediaQuery.maybeDisableAnimationsOf(context) ??
                                false
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        width: 50,
                        height: 50,
                        margin: const EdgeInsets.only(left: 11, right: 11),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color.withValues(
                            alpha: isSelected ? 0.2 : 0.14,
                          ),
                          border: isSelected
                              ? Border.all(color: color, width: 2)
                              : null,
                        ),
                        child: Icon(
                          DuneCategory.icon(category.iconKey),
                          size: 22,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        category.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DuneText.body(
                          context,
                          size: 12.5,
                          weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          height: 19 / 12.5,
                          color: isSelected ? tokens.text : tokens.textSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StartDate extends StatelessWidget {
  const _StartDate({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = tokens.isDay
        ? const Color(0xFF7C3806)
        : const Color(0xFFF29A4A);
    final weekday = AppLanguage.weekdayLong(date.weekday);
    final label = 'Mulai @date'.trParams({
      'date':
          '${weekday.substring(0, weekday.length < 3 ? weekday.length : 3)}, ${date.day} ${AppLanguage.monthShort(date.month)}',
    });
    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: DunePress(
          onTap: () {
            AppHaptics.tick();
            onTap();
          },
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  tokens.isDay ? DuneIcons.favsiang : DuneIcons.favmalam,
                  size: 20,
                  color: color,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.body(
                      context,
                      size: 14,
                      weight: FontWeight.w600,
                      color: color,
                    ),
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

/// Mingguan, Bulanan, Tahunan: yang dipilih melebar dan mendesak
/// tetangganya (`desak`), diisi oranye.
class _FrequencyRow extends StatelessWidget {
  const _FrequencyRow({required this.selected, required this.onChanged});

  final RecurringFrequency selected;
  final ValueChanged<RecurringFrequency> onChanged;

  String _label(RecurringFrequency f) => switch (f) {
    RecurringFrequency.weekly => 'Mingguan'.tr,
    RecurringFrequency.monthly => 'Bulanan'.tr,
    RecurringFrequency.yearly => 'Tahunan'.tr,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 8.0;
        const extra = 19.0;
        final base = (box.maxWidth - 2 * gap - extra) / 3;
        return Row(
          children: [
            for (final f in RecurringFrequency.values) ...[
              if (f != RecurringFrequency.values.first)
                const SizedBox(width: gap),
              DuneSpringBuilder(
                target: f == selected ? 1 : 0,
                spring: DuneSprings.lentur,
                builder: (context, t, _) => Semantics(
                  button: true,
                  selected: f == selected,
                  label: _label(f),
                  child: ExcludeSemantics(
                    child: DunePress(
                      onTap: () {
                        if (f != selected) AppHaptics.sel();
                        onChanged(f);
                      },
                      child: Container(
                        width: base + extra * t,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Color.lerp(
                              tokens.controlRim,
                              const Color(0x00000000),
                              t.clamp(0.0, 1.0),
                            )!,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color.lerp(
                                tokens.panelTop,
                                const Color(0xFFFFC482),
                                t.clamp(0.0, 1.0),
                              )!,
                              Color.lerp(
                                tokens.panelBottom,
                                const Color(0xFFE8862F),
                                t.clamp(0.0, 1.0),
                              )!,
                            ],
                          ),
                        ),
                        child: Text(
                          _label(f),
                          maxLines: 1,
                          style: DuneText.body(
                            context,
                            size: 14,
                            weight: FontWeight.w700,
                            color: Color.lerp(
                              tokens.text,
                              const Color(0xFF1A0F08),
                              t.clamp(0.0, 1.0),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Kotak "Ingatkan aku": sakelar, pilihan hari (hari itu atau 1 hari sebelum)
/// dan roda jam 3D yang terbuka saat chip waktu diketuk.
class _ReminderPanel extends StatefulWidget {
  const _ReminderPanel({
    required this.daysBefore,
    required this.onChanged,
    required this.minutes,
    required this.onMinutes,
    required this.permissionDenied,
  });

  final int? daysBefore;
  final ValueChanged<int?> onChanged;
  final int minutes;
  final ValueChanged<int> onMinutes;
  final bool permissionDenied;

  @override
  State<_ReminderPanel> createState() => _ReminderPanelState();
}

class _ReminderPanelState extends State<_ReminderPanel> {
  bool _wheel = false;

  String get _time =>
      '${(widget.minutes ~/ 60).toString().padLeft(2, '0')}.${(widget.minutes % 60).toString().padLeft(2, '0')}';

  void _tap(int days) {
    if (widget.daysBefore == days) {
      setState(() => _wheel = !_wheel);
    } else {
      widget.onChanged(days);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final on = widget.daysBefore != null;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: tokens.isDay
            ? tokens.text.withValues(alpha: 0.05)
            : const Color(0x9E1F120B),
        border: Border.all(color: tokens.controlRim),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 24,
                        child: Text(
                          'Ingatkan aku'.tr,
                          style: DuneText.body(
                            context,
                            size: 15.5,
                            weight: FontWeight.w600,
                            height: 24 / 15.5,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 20,
                        child: Text(
                          widget.daysBefore == 1
                              ? 'Notifikasi sehari sebelum'.tr
                              : 'Notifikasi di hari transaksi'.tr,
                          style: DuneText.body(
                            context,
                            size: 13,
                            weight: FontWeight.w400,
                            height: 20 / 13,
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSwitch(
                  value: on,
                  onChanged: (value) => widget.onChanged(value ? 0 : null),
                ),
              ],
            ),
            if (widget.permissionDenied && !on)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 4),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    'Izin notifikasi ditolak. Aktifkan di pengaturan perangkat supaya pengingat bisa berbunyi.'
                        .tr,
                    style: DuneText.body(
                      context,
                      size: 12.5,
                      weight: FontWeight.w500,
                      color: tokens.danger,
                    ),
                  ),
                ),
              ),
            if (on) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Yang terpilih memuat jamnya; mengetuknya lagi membuka roda
                  // jam.
                  _TimeChip(
                    label: widget.daysBefore == 0
                        ? 'Hari itu, @time'.trParams({'time': _time})
                        : 'Hari itu'.tr,
                    selected: widget.daysBefore == 0,
                    onTap: () => _tap(0),
                  ),
                  _TimeChip(
                    label: widget.daysBefore == 1
                        ? '1 hari sebelum, @time'.trParams({'time': _time})
                        : '1 hari sebelum'.tr,
                    selected: widget.daysBefore == 1,
                    onTap: () => _tap(1),
                  ),
                ],
              ),
              AnimatedSize(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _wheel
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: DuneTimeWheel(
                          minutes: widget.minutes,
                          onChanged: widget.onMinutes,
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final fill = tokens.isDay ? tokens.text : const Color(0xFFF1E6D2);
    final ink = tokens.isDay ? const Color(0xFFFFF6E8) : const Color(0xFF110C0A);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: DunePress(
          onTap: () {
            AppHaptics.sel();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: selected ? fill : const Color(0x00000000),
              border: selected ? null : Border.all(color: tokens.controlRim),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: DuneText.body(
                  context,
                  size: 13,
                  weight: FontWeight.w600,
                  color: selected ? ink : tokens.textSoft,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Roda jam 3D: dua kolom (jam dan menit) yang berhenti tepat di angka dan
/// berklik tiap angka. Tetap bisa diputar jari saat animasi sistem mati; di
/// sana hanya lengkungnya yang diratakan.
class DuneTimeWheel extends StatefulWidget {
  const DuneTimeWheel({
    super.key,
    required this.minutes,
    required this.onChanged,
  });

  /// Menit sejak tengah malam, 0 sampai 1439.
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  State<DuneTimeWheel> createState() => _DuneTimeWheelState();
}

class _DuneTimeWheelState extends State<DuneTimeWheel> {
  late final FixedExtentScrollController _hours = FixedExtentScrollController(
    initialItem: widget.minutes ~/ 60,
  );
  late final FixedExtentScrollController _mins = FixedExtentScrollController(
    initialItem: widget.minutes % 60,
  );

  @override
  void dispose() {
    _hours.dispose();
    _mins.dispose();
    super.dispose();
  }

  void _changed() {
    AppHaptics.sel();
    final h = _hours.selectedItem % 24;
    final m = _mins.selectedItem % 60;
    widget.onChanged(h * 60 + m);
  }

  Widget _column(
    BuildContext context,
    FixedExtentScrollController controller,
    int count,
    String semantic,
  ) {
    final tokens = DuneTokens.of(context);
    final flat = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Expanded(
      child: Semantics(
        label: semantic,
        child: ListWheelScrollView.useDelegate(
          controller: controller,
          itemExtent: 36,
          diameterRatio: 1.7,
          perspective: flat ? 0.0001 : 0.004,
          squeeze: 1.1,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: (_) => _changed(),
          childDelegate: ListWheelChildLoopingListDelegate(
            children: [
              for (var i = 0; i < count; i++)
                Center(
                  child: Text(
                    i.toString().padLeft(2, '0'),
                    style: DuneText.body(
                      context,
                      size: 20,
                      weight: FontWeight.w600,
                      color: tokens.text,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: tokens.text.withValues(alpha: 0.1),
              ),
            ),
          ),
          Row(
            children: [
              _column(context, _hours, 24, 'Jam'.tr),
              Text(
                ':',
                style: DuneText.body(context, size: 20, weight: FontWeight.w700),
              ),
              _column(context, _mins, 60, 'Menit'.tr),
            ],
          ),
        ],
      ),
    );
  }
}
