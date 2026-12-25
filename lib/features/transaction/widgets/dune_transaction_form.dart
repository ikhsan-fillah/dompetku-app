import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/skin.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/dune/dune_morph_text.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_progress.dart';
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
                        child: AppSpinner(
                          size: 18,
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
        child: DuneSpringBuilder(
          target: selected ? 1 : 0,
          builder: (context, t, child) => CustomPaint(
            key: tileKey,
            // Garis tepi menggambar diri sekali keliling ubin yang dipilih.
            foregroundPainter: _DrawnBorderPainter(
              progress: t.clamp(0.0, 1.0),
              color: tokens.accent,
              radius: 18,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: tokens.accent.withValues(
                  alpha: 0.12 * t.clamp(0.0, 1.0),
                ),
              ),
              child: child,
            ),
          ),
          child: SizedBox(
            width: width,
            height: height,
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
      ),
    );
  }
}

/// Garis tepi bulat-persegi yang tergambar sebagian menurut [progress],
/// dimulai dari kiri bawah searah jarum jam.
class _DrawnBorderPainter extends CustomPainter {
  const _DrawnBorderPainter({
    required this.progress,
    required this.color,
    required this.radius,
    this.stroke = 2, // ignore: unused_element_parameter
  });

  final double progress;
  final Color color;
  final double radius;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_DrawnBorderPainter old) =>
      old.progress != progress || old.color != color;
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

/// Satu pilihan simpan lain yang memisah dari tombol simpan.
class DuneSaveAction {
  const DuneSaveAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.actionKey,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Key? actionKey;
}

/// Tombol simpan 52 tinggi yang selalu terlihat di dasar lembar, dengan satu
/// tombol kecil di kanan untuk pilihan simpan lain. Keduanya satu bentuk yang
/// terbelah: sisi yang saling berhadapan hanya berjari-jari 8.
///
/// Gerak (W04): tulisan berubah huruf bila artinya berganti ("Isi jumlah
/// dulu" ke "Simpan transaksi"); mengetuk panah membuat tombol terbelah dan
/// dua pilihan memisah ke atas; saat [loading] tombol menyusut jadi cincin,
/// lalu [done] menggambar centang dan memercikkan titik sebelum halaman
/// ditutup.
class DuneSaveBar extends StatefulWidget {
  const DuneSaveBar({
    super.key,
    required this.label,
    required this.onSave,
    required this.loading,
    this.done = false,
    this.actions = const [],
  });

  final String label;
  final VoidCallback? onSave;
  final bool loading;

  /// Data sudah tersimpan; tampilkan centang dan percik.
  final bool done;

  /// Pilihan simpan lain; kosong berarti tombolnya tidak terbelah.
  final List<DuneSaveAction> actions;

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
  State<DuneSaveBar> createState() => _DuneSaveBarState();
}

class _DuneSaveBarState extends State<DuneSaveBar> {
  bool _open = false;

  bool get _busy => widget.loading || widget.done;

  @override
  void didUpdateWidget(DuneSaveBar old) {
    super.didUpdateWidget(old);
    final started = widget.loading && !old.loading;
    final finished = widget.done && !old.done;
    if (started || finished) AppHaptics.press();
    if (_busy && _open) _open = false;
  }

  void _toggle() {
    if (_busy) return;
    AppHaptics.sel();
    setState(() => _open = !_open);
  }

  @override
  Widget build(BuildContext context) {
    final split = widget.actions.isNotEmpty;
    final enabled = widget.onSave != null && !_busy;
    return LayoutBuilder(
      builder: (context, box) => DuneSpringBuilder(
        target: _open ? 1 : 0,
        spring: DuneSprings.lentur,
        builder: (context, o, _) => DuneSpringBuilder(
          target: _busy ? 1 : 0,
          builder: (context, b, _) {
            final open = o.clamp(0.0, 1.0);
            final busy = b.clamp(0.0, 1.0);
            final gap = (4 + 6 * open) * (1 - busy);
            final toggleWidth = split ? 54.0 * (1 - busy) : 0.0;
            final full = box.maxWidth - (split ? 54 : 0);
            final mainWidth = (full - gap + (52 - (full - gap)) * busy)
                .clamp(52.0, box.maxWidth)
                .toDouble();
            final inner = Radius.circular(8 + 18 * open);
            final left = BorderRadius.horizontal(
              left: const Radius.circular(26),
              right: split
                  ? Radius.lerp(inner, const Radius.circular(26), busy)!
                  : const Radius.circular(26),
            );
            final right = BorderRadius.horizontal(
              left: inner,
              right: const Radius.circular(26),
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (split && o > 0.001) _options(context, o),
                Center(
                  child: SizedBox(
                    width: mainWidth + gap + toggleWidth,
                    height: 52,
                    child: Row(
                      children: [
                        SizedBox(
                          width: mainWidth,
                          child: _mainButton(context, left, busy, enabled),
                        ),
                        SizedBox(width: gap),
                        if (split && toggleWidth > 0.5)
                          SizedBox(
                            width: toggleWidth,
                            child: Opacity(
                              opacity: (1 - busy * 1.6).clamp(0.0, 1.0),
                              child: _toggleButton(right, o),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _mainButton(
    BuildContext context,
    BorderRadius radius,
    double busy,
    bool enabled,
  ) {
    final ring = widget.loading || widget.done;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: DunePress(
        enabled: enabled,
        onTap: enabled
            ? () {
                AppHaptics.tick();
                widget.onSave!();
              }
            : null,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              height: 52,
              alignment: Alignment.center,
              decoration: DuneSaveBar.face(radius, enabled: widget.onSave != null),
              child: ring && busy >= 0.5
                  ? DuneProgressRing(
                      color: DuneSaveBar._ink,
                      done: widget.done,
                      size: 26,
                    )
                  : Opacity(
                      opacity: (1 - busy * 2).clamp(0.0, 1.0),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                DuneIcons.centang,
                                size: 20,
                                color: DuneSaveBar._ink,
                              ),
                              const SizedBox(width: 12),
                              DuneMorphText(
                                widget.label,
                                maxLines: 1,
                                style: DuneText.body(
                                  context,
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: DuneSaveBar._ink,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
            Positioned.fill(
              child: DuneSparks(
                active: widget.done,
                color: const Color(0xFFE8862F),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleButton(BorderRadius radius, double o) => Semantics(
    button: true,
    expanded: _open,
    label: 'Pilihan simpan lain'.tr,
    excludeSemantics: true,
    child: DunePress(
      key: const Key('save-branch'),
      onTap: _toggle,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: DuneSaveBar.face(radius),
        // Panah menghadap atas saat tertutup, ke bawah saat terbuka.
        child: Transform.rotate(
          angle: o * math.pi,
          child: const Icon(
            LucideIcons.chevronUp300,
            size: 20,
            color: DuneSaveBar._ink,
          ),
        ),
      ),
    ),
  );

  Widget _options(BuildContext context, double o) {
    final tokens = DuneTokens.of(context);
    final actions = widget.actions;
    return ClipRect(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: o.clamp(0.0, 1.0),
        child: IgnorePointer(
          ignoring: o < 0.6,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, action) in actions.indexed) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      // Pilihan muncul bergantian dari bawah.
                      final z = (o * 1.6 - (actions.length - 1 - i) * 0.35)
                          .clamp(0.0, 1.0);
                      return Opacity(
                        opacity: z,
                        child: Transform.translate(
                          offset: Offset(0, (1 - z) * 18),
                          child: Semantics(
                            button: true,
                            label: action.label,
                            excludeSemantics: true,
                            child: DunePress(
                              key: action.actionKey,
                              onTap: () {
                                AppHaptics.tick();
                                setState(() => _open = false);
                                action.onTap();
                              },
                              child: Container(
                                height: 52,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: tokens.panelRim),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      tokens.glassTop,
                                      tokens.panelBottom,
                                    ],
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      action.icon,
                                      size: 20,
                                      color: tokens.accent,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        action.label,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: DuneText.body(
                                          context,
                                          size: 14,
                                          weight: FontWeight.w700,
                                          color: tokens.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Satu pilihan pada [DuneKindSwitch].
class DuneKindOption<T> {
  const DuneKindOption({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconColor,
  });

  final T value;
  final String label;
  final IconData icon;
  final Color iconColor;
}

/// Pemilih jenis catatan (Pengeluaran, Pemasukan, Anggaran). Lensa kaca
/// berpindah dengan pegas pantul; yang terpilih melebar dan mendesak
/// tetangganya (W04 `desak`). Bisa diketuk atau diseret. Dengan teks besar
/// atau "kurangi gerak" lebarnya tetap sama dan hanya warna yang berganti.
class DuneKindSwitch<T> extends StatefulWidget {
  const DuneKindSwitch({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<DuneKindOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  State<DuneKindSwitch<T>> createState() => _DuneKindSwitchState<T>();
}

class _DuneKindSwitchState<T> extends State<DuneKindSwitch<T>> {
  static const _pad = 4.0;
  static const _grow = 0.16;

  List<double> _lefts = const [];
  List<double> _widths = const [];

  int get _index =>
      widget.options.indexWhere((o) => o.value == widget.selected);

  void _pick(double x) {
    if (_widths.isEmpty) return;
    var index = _widths.length - 1;
    for (var i = 0; i < _widths.length; i++) {
      if (x < _lefts[i] + _widths[i]) {
        index = i;
        break;
      }
    }
    final value = widget.options[index].value;
    if (value == widget.selected) return;
    AppHaptics.sel();
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final skin = Skin.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bigText = MediaQuery.textScalerOf(context).scale(1) > 1.15;
    final grow = reduce || bigText ? 0.0 : _grow;
    final count = widget.options.length;
    // Lensa kaca: putih susu di Siang, kilap amber di Malam.
    final thumb = tokens.isDay ? const Color(0xF2FFFFFF) : tokens.glassTop;
    return Container(
      padding: const EdgeInsets.all(_pad),
      decoration: BoxDecoration(
        color: skin.well,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: tokens.panelRim),
      ),
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _pick(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx),
          child: DuneSpringBuilder(
            target: _index < 0 ? 0 : _index.toDouble(),
            spring: DuneSprings.pantul,
            builder: (context, p, _) {
              double near(int i) => math.max(0.0, 1 - (p - i).abs());
              final weights = [for (var i = 0; i < count; i++) 1 + grow * near(i)];
              final sum = weights.fold<double>(0, (a, b) => a + b);
              final widths = [for (final w in weights) box.maxWidth * w / sum];
              final lefts = <double>[];
              var x = 0.0;
              for (final w in widths) {
                lefts.add(x);
                x += w;
              }
              _lefts = lefts;
              _widths = widths;
              final at = p.clamp(0.0, count - 1.0);
              final lo = at.floor();
              final hi = at.ceil();
              final frac = at - lo;
              final thumbLeft = lefts[lo] + (lefts[hi] - lefts[lo]) * frac;
              final thumbWidth = widths[lo] + (widths[hi] - widths[lo]) * frac;
              return SizedBox(
                height: 42,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: thumbLeft,
                      width: thumbWidth,
                      top: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: thumb,
                          borderRadius: BorderRadius.circular(21),
                          border: Border.all(color: tokens.panelRim),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    for (var i = 0; i < count; i++)
                      Positioned(
                        left: lefts[i],
                        width: widths[i],
                        top: 0,
                        bottom: 0,
                        child: Semantics(
                          button: true,
                          selected: i == _index,
                          label: widget.options[i].label,
                          excludeSemantics: true,
                          onTap: () {
                            if (i != _index) {
                              widget.onChanged(widget.options[i].value);
                            }
                          },
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    widget.options[i].icon,
                                    size: 16,
                                    color: widget.options[i].iconColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: _FitLabel(
                                      fit: !bigText,
                                      child: Text(
                                      widget.options[i].label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: DuneText.body(
                                        context,
                                        size: 13,
                                        weight: FontWeight.lerp(
                                          FontWeight.w600,
                                          FontWeight.w800,
                                          near(i),
                                        )!,
                                        color: Color.lerp(
                                          tokens.textSoft,
                                          tokens.text,
                                          near(i),
                                        ),
                                        height: 1.4,
                                      ),
                                    ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Label segmen: mengecil sedikit supaya tidak terpotong "..." di segmen yang
/// sempit. Teks yang diperbesar pengguna tidak diciutkan (di sana tetap
/// dipotong, lebar segmen sudah dibuat sama).
class _FitLabel extends StatelessWidget {
  const _FitLabel({required this.fit, required this.child});

  final bool fit;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      fit ? FittedBox(fit: BoxFit.scaleDown, child: child) : child;
}
