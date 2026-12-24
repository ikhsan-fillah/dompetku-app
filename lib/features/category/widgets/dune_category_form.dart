import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/lift_segmented.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/utils/haptics.dart';

/// Latar lembar Tambah kategori: gurun senja 470 lebar di x -40, y -170.
const duneCategoryFormScene = DuneScene(
  art: DuneArt.desert,
  width: 470,
  dx: -40,
  dy: -170,
  stops: [0.0, 0.4, 0.8],
  alphas: [0.1, 0.35, 0.8],
);

/// Isi lembar Tambah atau Edit kategori untuk tema Dune: pratinjau ikon 92
/// di atas lembar, lensa jenis, isian nama, sakelar Favorit, 15 ikon, 15
/// warna, dan tombol simpan. Keadaannya dipegang [CategoryFormSheet]; di sini
/// hanya tampilan dan panggilan balik, supaya tema klasik memakai logika yang
/// sama.
class DuneCategoryForm extends StatelessWidget {
  const DuneCategoryForm({
    super.key,
    required this.title,
    required this.saveLabel,
    required this.type,
    required this.onType,
    required this.nameController,
    required this.error,
    required this.onNameChanged,
    required this.isFavorite,
    required this.onFavorite,
    required this.iconKeys,
    required this.iconKey,
    required this.onIcon,
    required this.iconOf,
    required this.palette,
    required this.colorValue,
    required this.onColor,
    required this.onSave,
    required this.onClose,
  });

  final String title;
  final String saveLabel;
  final TransactionType type;

  /// Null saat mengedit: jenis kategori tidak bisa diganti.
  final ValueChanged<TransactionType>? onType;
  final TextEditingController nameController;
  final String? error;
  final ValueChanged<String> onNameChanged;
  final bool isFavorite;
  final ValueChanged<bool> onFavorite;
  final List<String> iconKeys;
  final String iconKey;
  final ValueChanged<String> onIcon;
  final IconData Function(String key) iconOf;
  final List<int> palette;
  final int colorValue;
  final ValueChanged<int> onColor;
  final VoidCallback onSave;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = DuneCategory.color(tokens, colorValue);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Preview(icon: iconOf(iconKey), color: color),
            const SizedBox(height: 18),
            Flexible(
              child: DuneSheetSurface(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: _panel(context, tokens, color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(BuildContext context, DuneTokens tokens, Color color) {
    final label = DuneText.body(
      context,
      size: 13.5,
      weight: FontWeight.w700,
      color: tokens.textSoft,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Judul dan tombol tutup: judul di y 29, tutup 46 di y 23 (lembar
        // mulai di y 0, pegangan memakai 20 pertama).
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
          child: _TypeLens(type: type, onType: onType),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _NameField(
            controller: nameController,
            error: error,
            onChanged: onNameChanged,
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 28,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Favorit'.tr,
                    style: DuneText.body(
                      context,
                      size: 15.5,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                AppSwitch(value: isFavorite, onChanged: onFavorite),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('Ikon'.tr, style: label),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _IconGrid(
            keys: iconKeys,
            selected: iconKey,
            color: color,
            iconOf: iconOf,
            onTap: onIcon,
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text('Warna'.tr, style: label),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: _ColorGrid(
            palette: palette,
            selected: colorValue,
            onTap: onColor,
          ),
        ),
        const SizedBox(height: 11),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DuneButton(
            label: saveLabel,
            icon: DuneIcons.centang,
            onPressed: onSave,
          ),
        ),
      ],
    );
  }
}

/// Pratinjau ikon 92 px di atas lembar: kaca bulat berisi ikon berwarna
/// kategori yang sedang dipilih.
class _Preview extends StatelessWidget {
  const _Preview({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      image: true,
      label: 'Pratinjau ikon'.tr,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: 92,
          child: DuneGlass(
            radius: 46,
            padding: EdgeInsets.zero,
            child: Center(
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: color),
                duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                builder: (context, value, _) => Icon(
                  icon,
                  size: 44,
                  color: value ?? tokens.text,
                ),
              ),
            ),
          ),
        ),
      ),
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
                    : [
                        const Color(0x991F120B),
                        const Color(0x99120A06),
                      ],
              ),
            ),
            child: Icon(DuneIcons.tutup, size: 20, color: tokens.text),
          ),
        ),
      ),
    );
  }
}

/// Lensa jenis: kaca yang menggelincir antara Pengeluaran dan Pemasukan.
class _TypeLens extends StatelessWidget {
  const _TypeLens({required this.type, required this.onType});

  final TransactionType type;
  final ValueChanged<TransactionType>? onType;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final thumb = tokens.isDay ? const Color(0xF2FFFFFF) : tokens.glassTop;
    final lens = LiftSegmented<TransactionType>(
      selected: type,
      onChanged: onType ?? (_) {},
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
      segments: [
        LiftSegment(
          value: TransactionType.expense,
          label: 'Pengeluaran'.tr,
          color: thumb,
        ),
        LiftSegment(
          value: TransactionType.income,
          label: 'Pemasukan'.tr,
          color: thumb,
        ),
      ],
    );
    // Saat mengedit, jenis dikunci: lensa tetap tampil tetapi tidak bisa
    // digeser.
    return onType == null ? IgnorePointer(child: lens) : lens;
  }
}

/// Isian nama di kotak 54 tinggi: keterangan kecil di atas, isi di bawah,
/// pesan galat (kosong atau kembar) tepat di bawah kotak.
class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.error,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final hasError = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 54,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: tokens.text.withValues(alpha: tokens.isDay ? 0.06 : 0.1),
            border: Border.all(
              color: hasError ? tokens.danger : tokens.controlRim,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 19,
                child: Text(
                  'Nama kategori'.tr,
                  style: DuneText.body(
                    context,
                    size: 12,
                    weight: FontWeight.w400,
                    color: tokens.textMuted,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 18,
                height: 24,
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  textInputAction: TextInputAction.done,
                  textAlignVertical: TextAlignVertical.center,
                  cursorColor: tokens.accent,
                  style: DuneText.body(
                    context,
                    size: 15,
                    weight: FontWeight.w600,
                    height: 24 / 15,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    hintText: 'Contoh: Makan siang'.tr,
                    hintStyle: DuneText.body(
                      context,
                      size: 15,
                      weight: FontWeight.w400,
                      height: 24 / 15,
                      color: tokens.textMuted.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 0, 0),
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

/// Lima ikon per baris, lingkaran 50. Yang terpilih bergaris warna kategori.
class _IconGrid extends StatelessWidget {
  const _IconGrid({
    required this.keys,
    required this.selected,
    required this.color,
    required this.iconOf,
    required this.onTap,
  });

  final List<String> keys;
  final String selected;
  final Color color;
  final IconData Function(String key) iconOf;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    const perRow = 5;
    final rows = (keys.length / perRow).ceil();
    return Column(
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) const SizedBox(height: 10),
          Row(
            children: [
              for (var c = 0; c < perRow; c++)
                Expanded(
                  child: r * perRow + c >= keys.length
                      ? const SizedBox(height: 50)
                      : Center(
                          child: _IconCell(
                            icon: iconOf(keys[r * perRow + c]),
                            selected: keys[r * perRow + c] == selected,
                            color: color,
                            tokens: tokens,
                            onTap: () => onTap(keys[r * perRow + c]),
                          ),
                        ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _IconCell extends StatelessWidget {
  const _IconCell({
    required this.icon,
    required this.selected,
    required this.color,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final Color color;
  final DuneTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      selected: selected,
      child: ExcludeSemantics(
        child: DunePress(
          onTap: () {
            if (!selected) AppHaptics.sel();
            onTap();
          },
          child: AnimatedContainer(
            duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? color : tokens.controlRim,
                width: selected ? 2 : 1,
              ),
              color: selected ? color.withValues(alpha: 0.18) : null,
              gradient: selected
                  ? null
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [tokens.panelTop, tokens.panelBottom],
                    ),
            ),
            child: Icon(
              icon,
              size: 22,
              color: selected ? color : tokens.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// Delapan warna per baris, bulatan 32 di dalam sel 44. Warnanya selalu
/// varian Malam yang terang supaya mudah dibedakan; yang terpilih berbingkai
/// krem dengan tanda centang.
class _ColorGrid extends StatelessWidget {
  const _ColorGrid({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final List<int> palette;
  final int selected;
  final ValueChanged<int> onTap;

  /// Warna yang sama persis, atau bila warna kategori lama tidak ada di
  /// palet ini, yang paling dekat rupanya (hanya tanda; nilai tersimpan baru
  /// berubah saat warna diketuk).
  int _activeIndex() {
    final exact = palette.indexOf(selected);
    if (exact >= 0) return exact;
    final target = DuneCategory.color(DuneTokens.night, selected);
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < palette.length; i++) {
      final c = Color(palette[i]);
      final d =
          (c.r - target.r) * (c.r - target.r) +
          (c.g - target.g) * (c.g - target.g) +
          (c.b - target.b) * (c.b - target.b);
      if (d < bestDistance) {
        bestDistance = d;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    const perRow = 8;
    final rows = (palette.length / perRow).ceil();
    final active = _activeIndex();
    return LayoutBuilder(
      builder: (context, box) {
        // Sel 44 bila muat; di layar sempit mengecil agar delapan sel muat.
        final cell = box.maxWidth.isFinite
            ? (box.maxWidth / perRow).clamp(0.0, 44.0)
            : 44.0;
        return Column(
          children: [
            for (var r = 0; r < rows; r++) ...[
              if (r > 0) const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var c = 0; c < perRow; c++)
                    if (r * perRow + c < palette.length)
                      _ColorCell(
                        value: palette[r * perRow + c],
                        selected: r * perRow + c == active,
                        size: cell,
                        onTap: () => onTap(palette[r * perRow + c]),
                      )
                    else
                      SizedBox(width: cell, height: cell),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ColorCell extends StatelessWidget {
  const _ColorCell({
    required this.value,
    required this.selected,
    required this.onTap,
    this.size = 44,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final fill = Color(value);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      selected: selected,
      child: ExcludeSemantics(
        child: DunePress(
          onTap: () {
            if (!selected) AppHaptics.sel();
            onTap();
          },
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: AnimatedContainer(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                width: selected ? 36 : 32,
                height: selected ? 36 : 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill,
                  border: selected
                      ? Border.all(
                          color: tokens.isDay
                              ? const Color(0xFFFFF6E6)
                              : const Color(0xFFF1E6D2),
                          width: 3,
                        )
                      : null,
                ),
                child: selected
                    ? const Icon(
                        DuneIcons.centang,
                        size: 18,
                        color: Color(0xFF1A0F08),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
