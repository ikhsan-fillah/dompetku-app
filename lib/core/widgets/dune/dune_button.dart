import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_morph_text.dart';
import 'dune_press.dart';
import 'dune_progress.dart';

/// [primary] rempah untuk aksi utama, [water] untuk tabungan dan cadangan,
/// [ghost] untuk aksi kedua, [danger] untuk yang tidak bisa diurungkan.
enum DuneButtonKind { primary, water, ghost, danger }

/// Tombol kapsul tema Dune. Letakkan di induk yang lebarnya terbatas.
///
/// Saat [loading] tombol yang lebarnya penuh menyusut jadi cincin berputar;
/// saat [done] cincin menutup, centang tergambar, dan percik memancar (W04
/// `proses`). Tulisan yang berganti berubah huruf demi huruf (`morf`).
class DuneButton extends StatefulWidget {
  const DuneButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = DuneButtonKind.primary,
    this.loading = false,
    this.done = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final DuneButtonKind kind;
  final bool loading;

  /// Selesai: cincin berganti centang dan percik. Tombol tidak bisa diketuk.
  final bool done;

  static const _shape = StadiumBorder();

  static (List<Color>, Color) _look(DuneButtonKind kind, DuneTokens tokens) =>
      switch (kind) {
        DuneButtonKind.primary => (
          const [Color(0xFFFFC482), Color(0xFFE8862F)],
          const Color(0xFF1A0F08),
        ),
        DuneButtonKind.water => (
          const [Color(0xFFB5E2FB), Color(0xFF6FBDEB)],
          const Color(0xFF06202F),
        ),
        DuneButtonKind.ghost => (
          [tokens.glassTop, tokens.panelBottom],
          tokens.text,
        ),
        DuneButtonKind.danger => (
          const [Color(0xFFB8482A), Color(0xFF9C3A20)],
          const Color(0xFFFFF1E8),
        ),
      };

  @override
  State<DuneButton> createState() => _DuneButtonState();
}

class _DuneButtonState extends State<DuneButton> {
  @override
  void didUpdateWidget(DuneButton old) {
    super.didUpdateWidget(old);
    final started = widget.loading && !old.loading;
    final finished = widget.done && !old.done;
    if (started || finished) AppHaptics.press();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final busy = widget.loading || widget.done;
    final enabled = widget.onPressed != null && !busy;
    final (colors, ink) = DuneButton._look(widget.kind, tokens);
    final kind = widget.kind;
    return Semantics(
      button: true,
      enabled: enabled,
      child: DuneSpringBuilder(
        target: busy ? 1 : 0,
        builder: (context, v, _) {
          final t = v.clamp(0.0, 1.0);
          final face = DunePress(
            enabled: enabled,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: kind == DuneButtonKind.ghost
                    ? StadiumBorder(side: BorderSide(color: tokens.controlRim))
                    : DuneButton._shape,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: widget.onPressed != null
                      ? colors
                      : [
                          for (final color in colors)
                            color.withValues(alpha: color.a * 0.45),
                        ],
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: DuneButton._shape,
                  onTap: enabled
                      ? () {
                          AppHaptics.tick();
                          widget.onPressed!();
                        }
                      : null,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: busy || t > 0
                        ? Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: (1 - t * 2).clamp(0.0, 1.0),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    child: _content(context, ink, flex: false),
                                  ),
                                ),
                              ),
                              if (busy && t >= 0.5)
                                DuneProgressRing(
                                  color: ink,
                                  done: widget.done,
                                  size: 26,
                                ),
                            ],
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: _content(context, ink, flex: true),
                          ),
                  ),
                ),
              ),
            ),
          );
          return _ShrinkToWidth(
            progress: t,
            target: 52,
            child: Stack(
              fit: StackFit.passthrough,
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                face,
                Positioned.fill(
                  child: DuneSparks(active: widget.done, color: colors.last),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, Color ink, {required bool flex}) {
    final label = DuneMorphText(
      widget.label,
      style: DuneText.body(
        context,
        size: 16,
        weight: FontWeight.w700,
        color: ink,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 20, color: ink),
          const SizedBox(width: 10),
        ],
        if (flex) Flexible(child: label) else label,
      ],
    );
  }
}

/// Menyusutkan lebar anak dari lebar penuh ke [target] menurut [progress],
/// tetap di tengah. Hanya bekerja bila lebar dari induk sudah pasti
/// (tombol selebar induknya); tombol yang membungkus isinya tidak berubah.
/// Pengukuran intrinsik diteruskan ke anak, jadi aman di dalam
/// `IntrinsicHeight`.
class _ShrinkToWidth extends SingleChildRenderObjectWidget {
  const _ShrinkToWidth({
    required this.progress,
    required this.target,
    required super.child,
  });

  final double progress;
  final double target;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderShrinkToWidth(progress, target);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderShrinkToWidth renderObject,
  ) {
    renderObject
      ..progress = progress
      ..target = target;
  }
}

class _RenderShrinkToWidth extends RenderShiftedBox {
  _RenderShrinkToWidth(this._progress, this._target) : super(null);

  double _progress;
  double _target;

  set progress(double value) {
    if (value == _progress) return;
    _progress = value;
    markNeedsLayout();
  }

  set target(double value) {
    if (value == _target) return;
    _target = value;
    markNeedsLayout();
  }

  BoxConstraints _childConstraints(BoxConstraints c) {
    if (!c.hasTightWidth || !c.maxWidth.isFinite || _progress <= 0) return c;
    final width = (c.maxWidth + (_target - c.maxWidth) * _progress)
        .clamp(math.min(_target, c.maxWidth), c.maxWidth)
        .toDouble();
    return c.copyWith(minWidth: width, maxWidth: width);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final size = child.getDryLayout(_childConstraints(constraints));
    return constraints.constrain(
      Size(
        constraints.hasTightWidth ? constraints.maxWidth : size.width,
        size.height,
      ),
    );
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_childConstraints(constraints), parentUsesSize: true);
    size = constraints.constrain(
      Size(
        constraints.hasTightWidth ? constraints.maxWidth : child.size.width,
        child.size.height,
      ),
    );
    (child.parentData! as BoxParentData).offset = Offset(
      (size.width - child.size.width) / 2,
      0,
    );
  }
}

/// Tombol ikon bulat 48 px untuk kepala halaman dan aksi di daftar.
class DuneIconButton extends StatelessWidget {
  const DuneIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = 0,
    this.onImage = false,
  });

  final IconData icon;

  /// Dibacakan pembaca layar dan muncul saat ditahan.
  final String label;
  final VoidCallback? onPressed;

  /// Angka kecil di sudut, misalnya jumlah draf. Nol berarti tidak tampil.
  final int badge;

  /// Tombol di atas gambar: diberi dasar [DuneTokens.onImageBase].
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Badge.count(
      count: badge,
      isLabelVisible: badge > 0,
      backgroundColor: tokens.accent,
      textColor: tokens.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onImage ? tokens.onImageBase : null,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: tokens.panelRim),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.glassTop, tokens.panelBottom],
            ),
          ),
          child: IconButton(
            tooltip: label,
            onPressed: onPressed,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: Icon(
              icon,
              size: 20,
              color: tokens.text.withValues(alpha: onPressed == null ? 0.4 : 1),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip pilihan: filter daftar, kategori, periode.
class DuneChip extends StatelessWidget {
  const DuneChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final ink = selected ? tokens.background : tokens.textSoft;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Area ketuk 48 px, tetapi chip yang terlihat hanya sekitar 36 px.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: selected ? tokens.text : tokens.panelTop,
                shape: StadiumBorder(
                  side: selected
                      ? BorderSide.none
                      : BorderSide(color: tokens.panelRim),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16, color: ink),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      maxLines: 1,
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
