import 'dart:ui' show FontFeature;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/motion.dart';

/// Potongan tampilan lembar Catat bertema Dune (L09). Isian, aturan, dan
/// pengendalinya tetap di `transaction_form_sheet.dart`; berkas ini hanya
/// bentuk dan geraknya, supaya tampilan klasik tidak ikut berubah.

/// Tombol bulat 42 untuk kepala lembar (galeri, pindai, tutup).
class DuneRoundButton extends StatelessWidget {
  const DuneRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Menampilkan cincin kecil sebagai ganti ikon (mis. struk sedang dibaca).
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      enabled: onPressed != null,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: DunePress(
          onTap: onPressed == null
              ? null
              : () {
                  AppHaptics.tick();
                  onPressed!();
                },
          child: DunePanel(
            radius: 21,
            padding: EdgeInsets.zero,
            child: SizedBox(
              width: 42,
              height: 42,
              child: Center(
                child: busy
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tokens.text,
                        ),
                      )
                    : Icon(
                        icon,
                        size: 20,
                        color: onPressed == null
                            ? tokens.textMuted.withValues(alpha: 0.5)
                            : tokens.text,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Angka besar di tengah lembar. Yang diketik tetap [TextField] biasa (supaya
/// keyboard, tempel, dan pembaca layar bekerja), tetapi teksnya transparan dan
/// yang terlihat adalah angka bergulir per digit di bawahnya.
///
/// [rejections] dinaikkan pemanggil saat isian ditolak (melewati batas
/// digit): angka tertahan, miring sedikit, lalu kembali dengan pegas.
class DuneAmountField extends StatefulWidget {
  const DuneAmountField({
    super.key,
    required this.controller,
    required this.color,
    required this.label,
    required this.inputFormatters,
    required this.onChanged,
    required this.rejections,
    this.leading = false,
  });

  /// Rata kiri (layar Buat anggaran), bukan di tengah (Catat).
  final bool leading;

  final TextEditingController controller;
  final Color color;
  final String label;
  final List<TextInputFormatter> inputFormatters;
  final ValueChanged<String> onChanged;
  final ValueListenable<int> rejections;

  @override
  State<DuneAmountField> createState() => _DuneAmountFieldState();
}

class _DuneAmountFieldState extends State<DuneAmountField>
    with SingleTickerProviderStateMixin {
  /// 1 saat angka terdorong ke samping, 0 saat diam.
  late final AnimationController _kick = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  @override
  void initState() {
    super.initState();
    widget.rejections.addListener(_reject);
  }

  @override
  void didUpdateWidget(DuneAmountField old) {
    super.didUpdateWidget(old);
    if (old.rejections != widget.rejections) {
      old.rejections.removeListener(_reject);
      widget.rejections.addListener(_reject);
    }
  }

  @override
  void dispose() {
    widget.rejections.removeListener(_reject);
    _kick.dispose();
    super.dispose();
  }

  void _reject() {
    AppHaptics.press();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _kick.animateWith(SpringSimulation(DuneSprings.pantul, 1, 0, 0));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final digitStyle = DuneText.body(
      context,
      size: widget.leading ? 42 : 44,
      weight: widget.leading ? FontWeight.w600 : FontWeight.w700,
      color: widget.color,
      height: 1.2,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final leading = widget.leading;
    return Column(
      crossAxisAlignment: leading
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          widget.label,
          style: DuneText.body(
            context,
            size: 13,
            weight: leading ? FontWeight.w500 : FontWeight.w600,
            color: tokens.text,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 53,
          child: Stack(
            alignment: leading ? Alignment.centerLeft : Alignment.center,
            children: [
              ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _kick,
                  builder: (context, child) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.translationValues(7 * _kick.value, 0, 0)
                      ..setEntry(0, 1, -0.06 * _kick.value),
                    child: child,
                  ),
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: widget.controller,
                    builder: (context, value, _) {
                      final empty = value.text.isEmpty;
                      final shown = empty ? '0' : value.text;
                      // Angka panjang mengecil, bukan terpotong.
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: leading
                            ? Alignment.centerLeft
                            : Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Rp',
                              style: DuneText.body(
                                context,
                                size: 30,
                                weight: FontWeight.w800,
                                color: widget.color,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Opacity(
                              opacity: empty ? 0.4 : 1,
                              child: RollingText(shown, style: digitStyle),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              Positioned.fill(
                child: Semantics(
                  textField: true,
                  label: widget.label,
                  child: TextField(
                    key: const ValueKey('dune-amount-input'),
                    controller: widget.controller,
                    keyboardType: TextInputType.number,
                    textAlign: leading ? TextAlign.start : TextAlign.center,
                    inputFormatters: widget.inputFormatters,
                    onChanged: widget.onChanged,
                    showCursor: false,
                    enableInteractiveSelection: false,
                    cursorColor: Colors.transparent,
                    style: digitStyle.copyWith(color: Colors.transparent),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isCollapsed: true,
                      filled: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Garis rempah di bawah angka, memudar di kedua ujung.
        Container(
          width: leading ? 186 : 196,
          height: 1.5,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                tokens.accent.withValues(alpha: leading ? 0.95 : 0),
                tokens.accent.withValues(alpha: 0.9),
                tokens.accent.withValues(alpha: 0),
              ],
              stops: leading ? const [0, 0.8, 1] : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kapsul tanggal di bawah angka.
class DuneDateChip extends StatelessWidget {
  const DuneDateChip({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: 'Pilih tanggal, @date'.trParams({'date': label}),
      excludeSemantics: true,
      child: DunePress(
        onTap: () {
          AppHaptics.tick();
          onTap();
        },
        child: DunePanel(
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(DuneIcons.kalender, size: 18, color: tokens.text),
              const SizedBox(width: 8),
              Text(
                label,
                style: DuneText.body(
                  context,
                  size: 12,
                  weight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu pilihan berupa ubin: kotak ikon di atas, nama di bawah. Dipakai untuk
/// kategori (76 × 84) dan metode pembayaran (84 × 86).
class DuneChoiceTile extends StatelessWidget {
  const DuneChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.glyph,
    this.width = 76,
    this.height = 84,
    this.labelSize = 11,
    this.tileKey,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Isi kotak ikon 44: biasanya [Icon] atau logo.
  final Widget glyph;
  final double width;
  final double height;
  final double labelSize;
  final Key? tileKey;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: DunePress(
        onTap: () {
          if (!selected) AppHaptics.sel();
          onTap();
        },
        child: AnimatedContainer(
          key: tileKey,
          duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: selected ? tokens.accent.withValues(alpha: 0.12) : null,
            border: Border.all(
              width: 2,
              color: selected ? tokens.accent : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DunePanel(
                radius: 16,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(child: glyph),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.body(
                  context,
                  size: labelSize,
                  weight: FontWeight.w600,
                  height: 1.4,
                  color: selected ? tokens.text : tokens.textSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Judul bagian kecil ("Kategori", "Metode pembayaran") dengan aksi opsional
/// di kanan.
class DuneFormLabel extends StatelessWidget {
  const DuneFormLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          style: DuneText.body(
            context,
            size: 12,
            weight: FontWeight.w700,
            height: 1.6,
          ),
        ),
      ),
      if (trailing != null) trailing!,
    ],
  );
}

/// Kartu "Detail tambahan": menutup, memperlihatkan ringkasan isinya, dan
/// terbuka menjadi dua kolom isian.
class DuneDetailCard extends StatelessWidget {
  const DuneDetailCard({
    super.key,
    required this.title,
    required this.summary,
    required this.open,
    required this.onToggle,
    required this.children,
  });

  final String title;
  final String summary;
  final bool open;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return DunePanel(
      radius: 20,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            label: title,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.tick();
                onToggle();
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: DuneText.body(
                              context,
                              size: 13,
                              weight: FontWeight.w700,
                              height: 1.5,
                            ),
                          ),
                          Text(
                            summary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              size: 13,
                              weight: FontWeight.w400,
                              height: 1.5,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? 0.25 : 0,
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        DuneIcons.kanan,
                        size: 18,
                        color: tokens.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Tinggi mengikuti pegas; saat tertutup isinya tidak dibangun.
          DuneSpringBuilder(
            target: open ? 1 : 0,
            spring: DuneSprings.lentur,
            builder: (context, v, _) {
              final factor = v.clamp(0.0, 1.0);
              if (factor <= 0.001 && !open) return const SizedBox.shrink();
              return ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: factor,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Kotak isian teks kecil di dalam [DuneDetailCard].
class DuneFieldBox extends StatelessWidget {
  const DuneFieldBox({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    required this.onChanged,
    this.action = TextInputAction.next,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final ValueChanged<String> onChanged;
  final TextInputAction action;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DunePanel(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
        height: 50,
        child: Row(
          children: [
            Icon(icon, size: 18, color: tokens.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: action,
                cursorColor: tokens.accent,
                style: DuneText.body(context, size: 13),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: DuneText.body(
                    context,
                    size: 13,
                    color: tokens.textMuted,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isCollapsed: true,
                  filled: false,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol simpan 52 tinggi yang selalu terlihat di dasar lembar, dengan satu
/// tombol kecil di kanan untuk pilihan simpan lain. Keduanya satu bentuk yang
/// terbelah: sisi yang saling berhadapan hanya berjari-jari 8.
class DuneSaveBar extends StatelessWidget {
  const DuneSaveBar({
    super.key,
    required this.label,
    required this.onSave,
    required this.loading,
    this.menu,
  });

  final String label;
  final VoidCallback? onSave;
  final bool loading;

  /// Tombol kecil di kanan (menu pilihan simpan lain); kosong bila tidak ada.
  final Widget Function(BuildContext context, BorderRadius radius)? menu;

  static const _ink = Color(0xFF1A0F08);

  static BoxDecoration face(BorderRadius radius, {bool enabled = true}) =>
      BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: enabled
              ? const [Color(0xFFFFC482), Color(0xFFE8862F)]
              : const [Color(0x66FFC482), Color(0x66E8862F)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59E8862F),
            blurRadius: 24,
            spreadRadius: -8,
            offset: Offset(0, 10),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final split = menu != null;
    final left = BorderRadius.horizontal(
      left: const Radius.circular(26),
      right: Radius.circular(split ? 8 : 26),
    );
    final right = const BorderRadius.horizontal(
      left: Radius.circular(8),
      right: Radius.circular(26),
    );
    final enabled = onSave != null && !loading;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            enabled: enabled,
            label: label,
            excludeSemantics: true,
            child: DunePress(
              enabled: enabled,
              onTap: enabled
                  ? () {
                      AppHaptics.tick();
                      onSave!();
                    }
                  : null,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: face(left, enabled: onSave != null),
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: _ink,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(DuneIcons.centang, size: 20, color: _ink),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DuneText.body(
                                context,
                                size: 15,
                                weight: FontWeight.w700,
                                color: _ink,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
        if (split) ...[
          const SizedBox(width: 4),
          SizedBox(width: 54, height: 52, child: menu!(context, right)),
        ],
      ],
    );
  }
}
