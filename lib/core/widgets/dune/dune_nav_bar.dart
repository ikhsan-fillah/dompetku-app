import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import '../app_bottom_nav.dart';
import '../fab_hold_menu.dart';
import 'dune_note_flight.dart';
import 'dune_surface.dart';

/// Navigasi bawah tema Dune. Perilakunya sama dengan [AppBottomNav]: ketuk,
/// geser antar tab, ketuk tombol rempah untuk mencatat, tahan untuk menunya.
class DuneNavBar extends StatefulWidget {
  const DuneNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.onAdd,
    this.fabMenu = const [],
    this.fabHint,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final List<FabMenuItem> fabMenu;
  final Widget? fabHint;

  static const double height = 66;
  static const double fabSize = 66;
  static const double fabRise = 26;
  static const double _fabGap = 76;

  @override
  State<DuneNavBar> createState() => _DuneNavBarState();
}

class _DuneNavBarState extends State<DuneNavBar>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    ('Beranda', DuneIcons.beranda),
    ('Transaksi', DuneIcons.transaksi),
    ('Anggaran', DuneIcons.anggaran),
    ('Profil', DuneIcons.profil),
  ];

  /// Lebar gelembung dan jarak antar pusat tab (prototipe: 66 dan 69,5).
  static const double _bubbleWidth = 62;
  static const double _bubbleHeight = 46;
  static const double _reach = 69.5;

  /// Pusat gelembung (x, dalam batang). Tak berbatas supaya pegas boleh
  /// melewati ujung dan jari boleh menariknya lewat batas.
  late final AnimationController _x = AnimationController.unbounded(
    vsync: this,
  );
  double? _width;

  /// Kelenturan sesaat dari kecepatan geser, 0 sampai 0,34.
  final ValueNotifier<double> _stretch = ValueNotifier(0);
  Timer? _calm;

  /// Selisih jari ke pusat gelembung saat mulai menyentuh, supaya gelembung
  /// tidak melompat ke bawah jari.
  double _grab = 0;
  double _downX = 0;
  Duration? _lastMove;

  /// Tab di bawah jari saat menggeser; null bila tidak menggeser.
  int? _lifted;

  double _center(int index, double width) {
    final slot = (width - DuneNavBar._fabGap) / 4;
    return index < 2
        ? slot * (index + 0.5)
        : slot * 2 + DuneNavBar._fabGap + slot * (index - 1.5);
  }

  int _nearest(double x, double width) {
    var best = 0;
    for (var i = 1; i < 4; i++) {
      if ((x - _center(i, width)).abs() < (x - _center(best, width)).abs()) {
        best = i;
      }
    }
    return best;
  }

  void _glideTo(int index, {double velocity = 0}) {
    final width = _width;
    if (width == null) return;
    final target = _center(index, width);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _x
        ..stop()
        ..value = target;
      return;
    }
    _x.animateWith(
      SpringSimulation(DuneSprings.lentur, _x.value, target, velocity),
    );
  }

  @override
  void didUpdateWidget(DuneNavBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex && _lifted == null) {
      _glideTo(widget.currentIndex, velocity: _x.velocity);
    }
  }

  @override
  void dispose() {
    _calm?.cancel();
    _x.dispose();
    _stretch.dispose();
    super.dispose();
  }

  double _rubber(double x, double width) {
    final low = _center(0, width);
    final high = _center(3, width);
    double soft(double over) => 60 * (1 - math.exp(-over / 60));
    if (x < low) return low - soft(low - x);
    if (x > high) return high + soft(x - high);
    return x;
  }

  void _dragStart(DragStartDetails d, double width) {
    _x.stop();
    _lastMove = d.sourceTimeStamp;
    _grab = _downX - _x.value;
    _lifted = _nearest(_x.value, width);
    AppHaptics.lift();
    setState(() {});
  }

  void _dragUpdate(DragUpdateDetails d, double width) {
    _x.value = _rubber(d.localPosition.dx - _grab, width);
    final now = d.sourceTimeStamp;
    final last = _lastMove;
    _lastMove = now;
    if (now != null && last != null && now > last) {
      final v = d.delta.dx / ((now - last).inMicroseconds / 1e6);
      _stretch.value = (v.abs() / 2400).clamp(0.0, 0.34);
      _calm?.cancel();
      _calm = Timer(const Duration(milliseconds: 70), () {
        if (mounted) _stretch.value = 0;
      });
    }
    final index = _nearest(_x.value, width);
    if (index != _lifted) {
      AppHaptics.sel();
      setState(() => _lifted = index);
    }
  }

  void _dragEnd(DragEndDetails d, double width) {
    _calm?.cancel();
    _stretch.value = 0;
    final vx = d.velocity.pixelsPerSecond.dx;
    final index = _nearest(_x.value + vx * 0.1, width);
    setState(() => _lifted = null);
    AppHaptics.tick();
    _glideTo(index, velocity: vx);
    if (index != widget.currentIndex) widget.onSelect(index);
  }

  void _dragCancel(double width) {
    _calm?.cancel();
    _stretch.value = 0;
    setState(() => _lifted = null);
    _glideTo(widget.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: DuneNavBar.height + DuneNavBar.fabRise,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            height: DuneNavBar.height,
            child: DuneGlass(
              radius: DuneNavBar.height / 2,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = box.maxWidth;
                  if (_width == null) {
                    _x.value = _center(widget.currentIndex, width);
                  } else if (_width != width && !_x.isAnimating) {
                    _x.value = _center(_lifted ?? widget.currentIndex, width);
                  }
                  _width = width;
                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragDown: (d) => _downX = d.localPosition.dx,
                    onHorizontalDragStart: (d) => _dragStart(d, width),
                    onHorizontalDragUpdate: (d) => _dragUpdate(d, width),
                    onHorizontalDragEnd: (d) => _dragEnd(d, width),
                    onHorizontalDragCancel: () => _dragCancel(width),
                    child: Stack(
                      children: [
                        _Bubble(x: _x, stretch: _stretch),
                        AnimatedBuilder(
                          animation: _x,
                          builder: (context, _) => Row(
                            children: [
                              for (final i in [0, 1])
                                _tab(i, _x.value - _center(i, width)),
                              const SizedBox(width: DuneNavBar._fabGap),
                              for (final i in [2, 3])
                                _tab(i, _x.value - _center(i, width)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: _SpiceButton(onTap: widget.onAdd, menu: widget.fabMenu),
          ),
          if (widget.fabHint != null)
            Positioned(top: 0, child: widget.fabHint!),
        ],
      ),
    );
  }

  Widget _tab(int index, double away) => Expanded(
    child: _NavTab(
      label: _tabs[index].$1.tr,
      icon: _tabs[index].$2,
      selected: index == widget.currentIndex,
      // 1 tepat di bawah gelembung, 0 sejauh satu tab.
      near: (1 - away.abs() / _reach).clamp(0.0, 1.0),
      onTap: () => widget.onSelect(index),
      // Tab Transaksi menangkap catatan yang baru disimpan (W13 `tangkap`).
      catchesNotes: index == 1,
    ),
  );
}

/// Gelembung penanda tab. Satu bentuk yang meluncur, melar searah geser
/// (lebar naik, tinggi turun) seperti tetes yang ditarik.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.x, required this.stretch});

  final AnimationController x;
  final ValueListenable<double> stretch;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([x, stretch]),
      builder: (context, _) {
        final q = math.max(
          stretch.value,
          (x.velocity.abs() / 2400).clamp(0.0, 0.34),
        );
        return Positioned(
          left: x.value - _DuneNavBarState._bubbleWidth / 2,
          top: (DuneNavBar.height - _DuneNavBarState._bubbleHeight) / 2,
          width: _DuneNavBarState._bubbleWidth,
          height: _DuneNavBarState._bubbleHeight,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(1 + q, 1 - q * 0.5, 1),
            child: DecoratedBox(
              key: const ValueKey('nav-bubble'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  _DuneNavBarState._bubbleHeight / 2,
                ),
                gradient: tokens.isDay
                    ? null
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x33FFECCE), Color(0x0FFFECCE)],
                      ),
                color: tokens.isDay ? const Color(0x8CFFFFFF) : null,
              ),
              child: CustomPaint(
                // Pendar di luar gelembung saja; bayangan biasa ikut mewarnai
                // bagian dalam yang tembus pandang.
                painter: OutsideShadowPainter(
                  radius: _DuneNavBarState._bubbleHeight / 2,
                  shadows: [
                    BoxShadow(
                      color: tokens.isDay
                          ? const Color(0xFF124A70)
                          : const Color(0x8C6CC4FF),
                      blurRadius: 18,
                      spreadRadius: -4,
                    ),
                  ],
                ),
                foregroundPainter: _BubbleRimPainter(),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Garis terang 1 px di atas dan garis gelap 1 px di bawah gelembung, seperti
/// `inset 0 1px 0` dan `inset 0 -1px 0` di prototipe.
class _BubbleRimPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    canvas.save();
    canvas.clipRRect(box);
    canvas.drawRRect(
      box.shift(const Offset(0, 1)).deflate(0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x8CFFF6E6),
    );
    canvas.drawRRect(
      box.shift(const Offset(0, -1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x40000000),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BubbleRimPainter old) => false;
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.near,
    required this.onTap,
    this.catchesNotes = false,
  });

  final bool catchesNotes;
  final String label;
  final IconData icon;
  final bool selected;
  final double near;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = tokens.text.withValues(alpha: 0.74 + 0.26 * near);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: SizedBox(
            width: 66,
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, -2 * near),
                  child: Transform.scale(
                    scale: 1 + 0.08 * near,
                    child: catchesNotes
                        ? DuneTabCatch(
                            child: Icon(icon, size: 22, color: color),
                          )
                        : Icon(icon, size: 22, color: color),
                  ),
                ),
                const SizedBox(height: 8),
                // Lebar tab tetap, jadi huruf besar dibatasi seperti label
                // navigasi bawaan sistem.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.15,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: DuneText.body(
                      context,
                      size: 11,
                      height: 1.25,
                      weight: FontWeight.w700,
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

/// Mengecilkan navigasi saat halaman digulir ke bawah (skala 0,82, turun 12)
/// dan mengembalikannya saat digulir ke atas.
class DuneNavShrink extends StatelessWidget {
  const DuneNavShrink({super.key, required this.compact, required this.child});

  final ValueListenable<bool> compact;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: compact,
    child: child,
    builder: (context, small, child) => DuneSpringBuilder(
      target: small ? 1 : 0,
      spring: DuneSprings.lentur,
      child: child,
      builder: (context, r, child) => Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.translationValues(0, 12 * r, 0)
          ..scaleByDouble(1 - 0.18 * r, 1 - 0.18 * r, 1, 1),
        child: child,
      ),
    ),
  );
}

/// Mendengarkan gulir halaman di bawahnya untuk [DuneNavShrink]. Perubahan
/// arah baru dihitung setelah bergeser lebih dari 14 piksel (kontrol prototipe).
class DuneNavScrollListener extends StatefulWidget {
  const DuneNavScrollListener({
    super.key,
    required this.compact,
    required this.child,
  });

  final ValueNotifier<bool> compact;
  final Widget child;

  @override
  State<DuneNavScrollListener> createState() => _DuneNavScrollListenerState();
}

class _DuneNavScrollListenerState extends State<DuneNavScrollListener> {
  double _anchor = 0;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is! ScrollUpdateNotification) return false;
    final y = n.metrics.pixels;
    if ((y - _anchor).abs() <= 14) return false;
    widget.compact.value = y > _anchor && y > 70;
    _anchor = y;
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      );
}

class _SpiceButton extends StatelessWidget {
  const _SpiceButton({required this.onTap, required this.menu});

  final VoidCallback onTap;
  final List<FabMenuItem> menu;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Tambah transaksi'.tr,
    // Menu bisa dipakai tanpa gestur tahan lewat aksi semantik.
    customSemanticsActions: {
      for (final item in menu)
        CustomSemanticsAction(label: item.label): item.onSelected,
    },
    child: menu.isEmpty
        ? _button(context, onTap)
        : FabHoldMenuButton(items: menu, onTap: onTap, builder: _button),
  );

  Widget _button(BuildContext context, VoidCallback onTap) => Stack(
    clipBehavior: Clip.none,
    children: [
      // Cincin halus di sekeliling tombol (prototipe menganimasikannya
      // berdenyut terus; di app dibuat diam, tanpa gerak berulang).
      Positioned(
        left: -10,
        top: -10,
        right: -10,
        bottom: -10,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x59E8862F)),
            ),
          ),
        ),
      ),
      _disc(context, onTap),
    ],
  );

  Widget _disc(BuildContext context, VoidCallback onTap) => Container(
    width: DuneNavBar.fabSize,
    height: DuneNavBar.fabSize,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-0.3, -0.4),
        radius: 0.85,
        stops: [0, 0.48, 1],
        colors: [Color(0xFFFFB868), Color(0xFFE8862F), Color(0xFF9C4A12)],
      ),
      border: Border.all(
        width: 5,
        strokeAlign: BorderSide.strokeAlignOutside,
        color: DuneTokens.of(context).isDay
            ? const Color(0x8CE9D4B4)
            : const Color(0x8C110C0A),
      ),
      boxShadow: const [
        BoxShadow(color: Color(0x38FFECCE), spreadRadius: 6),
        BoxShadow(
          color: Color(0xA6E8862F),
          blurRadius: 26,
          spreadRadius: -6,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const Icon(DuneIcons.tambah, size: 28, color: Color(0xFF1A0F08)),
      ),
    ),
  );
}
