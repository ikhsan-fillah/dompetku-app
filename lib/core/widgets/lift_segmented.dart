import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../motion/dune_spring.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/dune/dune_theme.dart';
import '../theme/skin.dart';
import '../theme/dune/dune_tokens.dart';
import '../utils/haptics.dart';
import 'dune/dune_surface.dart';

/// Satu opsi pada [LiftSegmented]. [color] mewarnai thumb saat opsi ini aktif.
class LiftSegment<T> {
  const LiftSegment({
    required this.value,
    required this.label,
    required this.color,
    this.icon,
    this.iconColor,
  });

  final T value;
  final String label;
  final Color color;

  /// Ikon kecil sebelum label (hanya di tema Dune); warnanya [iconColor]
  /// atau warna label.
  final IconData? icon;
  final Color? iconColor;
}

/// Indeks segmen di bawah posisi [x] pada lebar [width] dengan [count] segmen
/// sama lebar. Hasil dijepit ke 0..count-1, jadi jari boleh keluar dari
/// wadah tanpa kehilangan segmen ujung.
int liftSegmentIndexForX(double x, double width, int count) {
  if (count <= 1 || width <= 0) return 0;
  final index = (x / (width / count)).floor();
  return index.clamp(0, count - 1);
}

/// Segmen pilihan dengan "thumb" yang terangkat: saat ditekan thumb sedikit
/// membesar dan berbayang, lalu mengikuti jari ke segmen lain tanpa jari
/// diangkat. Wadahnya tidak ikut membesar. Ketuk biasa tetap memilih.
///
/// Saat diam tampilannya sama dengan segmen bergaya `_ModeToggle`: wadah
/// `paper2`, thumb berwarna per opsi, teks putih pada opsi aktif.
class LiftSegmented<T> extends StatefulWidget {
  const LiftSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.verticalPadding = 9,
    this.minHeight = 0,
    this.labelSize = 12.5,
    this.activeLabelColor = Colors.white,
    this.inactiveLabelColor = AppColors.mut,
    this.activeWeight = FontWeight.w700,
    this.inactiveWeight = FontWeight.w700,
    this.thumbRadius = AppRadius.chip,
    this.thumbBorderColor,
    this.containerRadius = AppRadius.field,
    this.containerBorderColor,
    this.padding = 3,
  });

  final List<LiftSegment<T>> segments;
  final T? selected;
  final ValueChanged<T> onChanged;

  /// Padding atas-bawah tiap opsi; menentukan tinggi segmen.
  final double verticalPadding;

  /// Tinggi minimum tiap opsi (0 = ikut padding).
  final double minHeight;
  final double labelSize;
  final Color activeLabelColor;
  final Color inactiveLabelColor;
  final FontWeight activeWeight;
  final FontWeight inactiveWeight;
  final double thumbRadius;

  /// Garis tepi thumb (mis. thumb berlatar kartu); null = tanpa garis.
  final Color? thumbBorderColor;

  /// Radius dan garis tepi wadah; bawaan sama dengan toggle di lembar catat.
  final double containerRadius;
  final Color? containerBorderColor;

  /// Jarak wadah ke thumb.
  final double padding;

  static const double liftScaleX = 1.1;
  static const double liftScaleY = 1.22;
  static const Duration settle = Duration(milliseconds: 320);

  @override
  State<LiftSegmented<T>> createState() => _LiftSegmentedState<T>();
}

class _LiftSegmentedState<T> extends State<LiftSegmented<T>>
    with SingleTickerProviderStateMixin {
  /// Posisi x jari di dalam wadah; null bila tidak ditekan.
  double? _fingerX;
  int? _hover;
  bool _dragging = false;
  double _width = 0;

  /// Dune: selisih letak lensa dari segmen terpilih (piksel), digerakkan
  /// pegas lentur, atau mengikuti jari saat ditekan.
  late final AnimationController _lens = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );
  double _lensVelocity = 0;

  @override
  void dispose() {
    _lens.dispose();
    super.dispose();
  }

  double get _slot =>
      widget.segments.isEmpty ? 0 : _width / widget.segments.length;

  double _restFor(int index) => (index < 0 ? 0 : index) * _slot;

  @override
  void didUpdateWidget(LiftSegmented<T> old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    final oldIndex = old.segments.indexWhere((s) => s.value == old.selected);
    final shift = _restFor(oldIndex) - _restFor(_selectedIndex);
    _lens.value += shift;
    _settleLens();
  }

  void _settleLens({double velocity = 0}) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _lens.stop();
      _lens.value = 0;
      return;
    }
    _lens.animateWith(
      SpringSimulation(DuneSprings.lentur, _lens.value, 0, velocity),
    );
  }

  /// Ketuk: lensa menggelincir ke segmen di bawah jari dengan pegas.
  void _glideTo(int index) {
    final target = _restFor(index) - _restFor(_selectedIndex);
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _lens.stop();
      _lens.value = target;
      return;
    }
    _lens.animateWith(
      SpringSimulation(DuneSprings.lentur, _lens.value, target, _lens.velocity),
    );
  }

  void _followFinger(double x) {
    final left = (x - _slot / 2).clamp(0.0, math.max(0.0, _width - _slot));
    final next = left - _restFor(_selectedIndex);
    _lensVelocity = (next - _lens.value) * 60;
    _lens.stop();
    _lens.value = next;
  }

  int get _selectedIndex {
    final i = widget.segments.indexWhere((s) => s.value == widget.selected);
    return i;
  }

  bool get _pressed => _fingerX != null;

  void _press(double x) {
    final index = liftSegmentIndexForX(x, _width, widget.segments.length);
    if (!_pressed) AppHaptics.lift();
    _moveTo(x, index, follow: false);
  }

  void _moveTo(double x, int index, {bool follow = true}) {
    if (Skin.of(context).isDune) {
      if (follow) {
        _followFinger(x);
      } else {
        _glideTo(index);
      }
    }
    setState(() {
      _fingerX = x.clamp(0.0, _width);
      if (_hover != null && _hover != index) AppHaptics.sel();
      _hover = index;
    });
  }

  void _release({required bool commit}) {
    final hover = _hover;
    if (Skin.of(context).isDune) {
      // Bila segmen berubah, didUpdateWidget menggeser acuan lensa.
      _settleLens(velocity: _dragging ? _lensVelocity : _lens.velocity);
      _lensVelocity = 0;
    }
    setState(() {
      _fingerX = null;
      _hover = null;
      _dragging = false;
    });
    if (commit && hover != null && hover != _selectedIndex) {
      widget.onChanged(widget.segments[hover].value);
    }
  }

  Widget _label(int i, Color color, FontWeight weight) {
    final segment = widget.segments[i];
    final text = Text(
      segment.label,
      // Di Dune satu keluarga huruf dengan halaman di sekitarnya.
      style: Skin.of(context).isDune
          ? DuneText.body(
              context,
              size: widget.labelSize,
              weight: weight,
              color: color,
              height: 1.4,
            )
          : AppText.body(size: widget.labelSize, weight: weight, color: color),
    );
    final icon = segment.icon;
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: widget.labelSize + 3,
          color: segment.iconColor ?? color,
        ),
        const SizedBox(width: 6),
        Flexible(child: text),
      ],
    );
  }

  /// Dune: lensa kaca yang menggelincir dengan pegas, melar menurut kecepatan.
  /// Teks di bawah lensa digambar ulang di lapisan kedua dengan warna aktif
  /// dan dipotong tepat di tepi lensa.
  Widget _buildLens(BuildContext context) {
    final count = widget.segments.length;
    final activeIndex = _hover ?? _selectedIndex;
    final lensColor = activeIndex >= 0
        ? widget.segments[activeIndex].color
        : Colors.transparent;
    final tokens = DuneTokens.of(context);
    return DuneThinGlass(
      radius: widget.containerRadius,
      child: Padding(
        padding: EdgeInsets.all(widget.padding),
        child: LayoutBuilder(
          builder: (context, box) {
            _width = box.maxWidth;
            final slot = count == 0 ? 0.0 : box.maxWidth / count;
            Widget labels(
              Color Function(int) color,
              FontWeight Function(int) w,
            ) => Row(
              children: [
                for (var i = 0; i < count; i++)
                  Expanded(
                    child: Container(
                      constraints: BoxConstraints(minHeight: widget.minHeight),
                      padding: EdgeInsets.symmetric(
                        vertical: widget.verticalPadding,
                      ),
                      alignment: Alignment.center,
                      child: _label(i, color(i), w(i)),
                    ),
                  ),
              ],
            );
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _press(d.localPosition.dx),
              onTapUp: (_) => _release(commit: true),
              onTapCancel: () {
                scheduleMicrotask(() {
                  if (mounted && !_dragging) _release(commit: false);
                });
              },
              onHorizontalDragStart: (d) {
                _dragging = true;
                _press(d.localPosition.dx);
              },
              onHorizontalDragUpdate: (d) {
                final x = d.localPosition.dx;
                _moveTo(x, liftSegmentIndexForX(x, _width, count));
              },
              onHorizontalDragEnd: (_) => _release(commit: true),
              onHorizontalDragCancel: () => _release(commit: false),
              child: AnimatedBuilder(
                animation: _lens,
                builder: (context, _) {
                  final rest = _restFor(_selectedIndex);
                  final v = _pressed ? _lensVelocity : _lens.velocity;
                  final stretch = (v.abs() / 2600).clamp(0.0, 0.24);
                  final width = slot * (1 + stretch);
                  final left =
                      rest +
                      _lens.value -
                      (width - slot) / 2 -
                      (v >= 0 ? 1 : -1) * slot * stretch * 0.18;
                  final squash = 1 - stretch * 0.4;
                  final radius = BorderRadius.circular(widget.thumbRadius);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (_selectedIndex >= 0 || _pressed)
                        Positioned(
                          left: left,
                          width: width,
                          top: 0,
                          bottom: 0,
                          child: Transform.scale(
                            scaleY: squash,
                            child: DecoratedBox(
                              key: const ValueKey('lens-thumb'),
                              decoration: BoxDecoration(
                                color: lensColor,
                                borderRadius: radius,
                                border: Border.all(
                                  color: duneEdgeColor(tokens),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: _pressed ? 0.28 : 0.18,
                                    ),
                                    blurRadius: _pressed ? 12 : 6,
                                    offset: Offset(0, _pressed ? 4 : 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      // Dasar: teks tidak aktif; dibaca pembaca layar.
                      for (var i = 0; i < count; i++)
                        Positioned(
                          left: i * slot,
                          width: slot,
                          top: 0,
                          bottom: 0,
                          child: Semantics(
                            button: true,
                            selected: i == _selectedIndex,
                            label: widget.segments[i].label,
                            excludeSemantics: true,
                            onTap: () {
                              if (i != _selectedIndex) {
                                widget.onChanged(widget.segments[i].value);
                              }
                            },
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ExcludeSemantics(
                        child: labels(
                          (_) => widget.inactiveLabelColor,
                          (_) => widget.inactiveWeight,
                        ),
                      ),
                      // Lapisan lensa: teks aktif, dipotong seukuran lensa.
                      if (_selectedIndex >= 0 || _pressed)
                        ExcludeSemantics(
                          child: ClipPath(
                            key: const ValueKey('lens-labels-active'),
                            clipper: _LensClipper(
                              Rect.fromLTWH(left, 0, width, 1e4),
                              widget.thumbRadius,
                            ),
                            child: labels(
                              (_) => widget.activeLabelColor,
                              (_) => widget.activeWeight,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (Skin.of(context).isDune) return _buildLens(context);
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final count = widget.segments.length;
    final activeIndex = _hover ?? _selectedIndex;
    final dragColor = activeIndex >= 0
        ? widget.segments[activeIndex].color
        : Colors.transparent;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Skin.of(context).well,
        borderRadius: BorderRadius.circular(widget.containerRadius),
        border: widget.containerBorderColor == null
            ? null
            : Border.all(color: widget.containerBorderColor!),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          _width = box.maxWidth;
          final slot = count == 0 ? 0.0 : box.maxWidth / count;
          final restLeft = (_selectedIndex < 0 ? 0 : _selectedIndex) * slot;
          // Thumb mengikuti jari selama ditekan; selain itu menetap di segmen.
          final left = _pressed
              ? (_fingerX! - slot / 2).clamp(0.0, box.maxWidth - slot)
              : restLeft;
          final thumbDuration = reduce
              ? Duration.zero
              : (_pressed ? Duration.zero : LiftSegmented.settle);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _press(d.localPosition.dx),
            onTapUp: (_) => _release(commit: true),
            onTapCancel: () {
              // Saat seret mendatar menang, batal tap datang lebih dulu;
              // tunggu sebentar agar seret yang melanjutkan.
              scheduleMicrotask(() {
                if (mounted && !_dragging) _release(commit: false);
              });
            },
            onHorizontalDragStart: (d) {
              _dragging = true;
              _press(d.localPosition.dx);
            },
            onHorizontalDragUpdate: (d) {
              final x = d.localPosition.dx;
              _moveTo(x, liftSegmentIndexForX(x, _width, count));
            },
            onHorizontalDragEnd: (_) => _release(commit: true),
            onHorizontalDragCancel: () => _release(commit: false),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (_selectedIndex >= 0 || _pressed)
                  AnimatedPositioned(
                    duration: thumbDuration,
                    curve: Curves.easeOutBack,
                    left: left,
                    top: 0,
                    bottom: 0,
                    width: slot,
                    child: _Thumb(
                      color: dragColor,
                      lifted: _pressed,
                      reduce: reduce,
                      radius: widget.thumbRadius,
                      borderColor: widget.thumbBorderColor,
                    ),
                  ),
                Row(
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == _selectedIndex,
                          label: widget.segments[i].label,
                          excludeSemantics: true,
                          onTap: () {
                            if (i != _selectedIndex) {
                              widget.onChanged(widget.segments[i].value);
                            }
                          },
                          child: Container(
                            constraints: BoxConstraints(
                              minHeight: widget.minHeight,
                            ),
                            padding: EdgeInsets.symmetric(
                              vertical: widget.verticalPadding,
                            ),
                            alignment: Alignment.center,
                            child: AnimatedDefaultTextStyle(
                              duration: reduce
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                              style: AppText.body(
                                size: widget.labelSize,
                                weight: i == activeIndex
                                    ? widget.activeWeight
                                    : widget.inactiveWeight,
                                color: i == activeIndex
                                    ? widget.activeLabelColor
                                    : widget.inactiveLabelColor,
                              ),
                              child: Text(widget.segments[i].label),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LensClipper extends CustomClipper<Path> {
  _LensClipper(this.rect, this.radius);

  final Rect rect;
  final double radius;

  @override
  Path getClip(Size size) {
    final clipped = Rect.fromLTRB(rect.left, 0, rect.right, size.height);
    return Path()
      ..addRRect(RRect.fromRectAndRadius(clipped, Radius.circular(radius)));
  }

  @override
  bool shouldReclip(_LensClipper old) =>
      old.rect != rect || old.radius != radius;
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.color,
    required this.lifted,
    required this.reduce,
    required this.radius,
    this.borderColor,
  });

  final Color color;
  final bool lifted;
  final bool reduce;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: lifted ? 1 : 0),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      builder: (context, t, child) => Transform.scale(
        scaleX: 1 + (LiftSegmented.liftScaleX - 1) * t,
        scaleY: 1 + (LiftSegmented.liftScaleY - 1) * t,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radius),
            border: borderColor == null
                ? null
                : Border.all(color: borderColor!),
            boxShadow: t == 0
                ? null
                : [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.16 * t),
                      blurRadius: 12 * t,
                      offset: Offset(0, 4 * t),
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}
