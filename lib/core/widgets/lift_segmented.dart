import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/skin.dart';
import '../utils/haptics.dart';

/// Satu opsi pada [LiftSegmented]. [color] mewarnai thumb saat opsi ini aktif.
class LiftSegment<T> {
  const LiftSegment({
    required this.value,
    required this.label,
    required this.color,
  });

  final T value;
  final String label;
  final Color color;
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

  static const double liftScaleX = 1.1;
  static const double liftScaleY = 1.22;
  static const Duration settle = Duration(milliseconds: 320);

  @override
  State<LiftSegmented<T>> createState() => _LiftSegmentedState<T>();
}

class _LiftSegmentedState<T> extends State<LiftSegmented<T>> {
  /// Posisi x jari di dalam wadah; null bila tidak ditekan.
  double? _fingerX;
  int? _hover;
  bool _dragging = false;
  double _width = 0;

  int get _selectedIndex {
    final i = widget.segments.indexWhere((s) => s.value == widget.selected);
    return i;
  }

  bool get _pressed => _fingerX != null;

  void _press(double x) {
    final index = liftSegmentIndexForX(x, _width, widget.segments.length);
    if (!_pressed) AppHaptics.lift();
    _moveTo(x, index);
  }

  void _moveTo(double x, int index) {
    setState(() {
      _fingerX = x.clamp(0.0, _width);
      if (_hover != null && _hover != index) AppHaptics.sel();
      _hover = index;
    });
  }

  void _release({required bool commit}) {
    final hover = _hover;
    setState(() {
      _fingerX = null;
      _hover = null;
      _dragging = false;
    });
    if (commit && hover != null && hover != _selectedIndex) {
      widget.onChanged(widget.segments[hover].value);
    }
  }

  @override
  Widget build(BuildContext context) {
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
