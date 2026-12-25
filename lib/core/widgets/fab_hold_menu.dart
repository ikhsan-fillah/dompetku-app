import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/dune/dune_theme.dart';
import '../theme/dune/dune_tokens.dart';
import '../utils/haptics.dart';
import 'dune/dune_fab_menu.dart';
import 'dune/dune_surface.dart';

/// Satu pilihan pada menu tahan-geser FAB.
class FabMenuItem {
  const FabMenuItem({
    required this.label,
    required this.icon,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final VoidCallback onSelected;
}

/// Indeks item yang ada di bawah [point], atau null. Setiap rect diperlebar
/// [slop] ke semua sisi supaya jari tidak perlu pas di tepi.
int? fabMenuHitIndex(Offset point, List<Rect> rects, {double slop = 8}) {
  for (var i = 0; i < rects.length; i++) {
    if (rects[i].inflate(slop).contains(point)) return i;
  }
  return null;
}

/// Susunan rect item menu, menumpuk ke atas dari [fabTopCenter]. Item pertama
/// paling atas, item terakhir paling dekat FAB.
List<Rect> fabMenuRects({
  required Offset fabTopCenter,
  required int count,
  double itemWidth = FabHoldMenuLayout.itemWidth,
  double itemHeight = FabHoldMenuLayout.itemHeight,
  double gap = FabHoldMenuLayout.gap,
  double lift = FabHoldMenuLayout.liftFromFab,
}) {
  return [
    for (var i = 0; i < count; i++)
      Rect.fromLTWH(
        fabTopCenter.dx - itemWidth / 2,
        fabTopCenter.dy -
            lift -
            (count - i) * itemHeight -
            (count - 1 - i) * gap,
        itemWidth,
        itemHeight,
      ),
  ];
}

abstract final class FabHoldMenuLayout {
  static const double itemWidth = 176;
  static const double itemHeight = 46;
  static const double gap = 10;
  static const double liftFromFab = 14;
}

/// Pembungkus tombol tambah: ketuk singkat memanggil [onTap]; menahan
/// [holdDuration] membuka menu mengambang. Selama jari masih menekan, geser
/// menyorot item di bawah jari; lepas di atas item menjalankannya, lepas di
/// luar menutup menu.
class FabHoldMenuButton extends StatefulWidget {
  const FabHoldMenuButton({
    super.key,
    required this.items,
    required this.onTap,
    required this.builder,
    this.holdDuration = const Duration(milliseconds: 170),
  });

  final List<FabMenuItem> items;
  final VoidCallback onTap;

  /// Tampilan FAB. [onTap] sudah menimbang menu yang terbuka.
  final Widget Function(BuildContext context, VoidCallback onTap) builder;
  final Duration holdDuration;

  @override
  State<FabHoldMenuButton> createState() => _FabHoldMenuButtonState();
}

class _FabHoldMenuButtonState extends State<FabHoldMenuButton> {
  Timer? _holdTimer;
  Offset? _downAt;
  OverlayEntry? _entry;
  final ValueNotifier<int?> _hover = ValueNotifier<int?>(null);
  List<Rect> _rects = const [];
  bool _suppressTap = false;
  Offset _lastPosition = Offset.zero;

  bool get _open => _entry != null;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _entry?.remove();
    _entry = null;
    _hover.dispose();
    super.dispose();
  }

  void _onDown(PointerDownEvent e) {
    _suppressTap = false;
    _downAt = e.position;
    _lastPosition = e.position;
    _holdTimer?.cancel();
    _holdTimer = Timer(widget.holdDuration, _openMenu);
  }

  void _openMenu() {
    if (!mounted || _open) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final topLeft = box.localToGlobal(Offset.zero);
    final fabTopCenter = Offset(topLeft.dx + box.size.width / 2, topLeft.dy);
    final fabCenter = box.localToGlobal(box.size.center(Offset.zero));
    final dune = DuneTokens.maybeOf(context) != null;
    _rects = dune
        ? duneFabMenuRects(fabCenter: fabCenter, count: widget.items.length)
        : fabMenuRects(fabTopCenter: fabTopCenter, count: widget.items.length);
    _suppressTap = true;
    _hover.value = fabMenuHitIndex(_lastPosition, _rects);
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final overlay = Overlay.of(context, rootOverlay: true);
    // Overlay berada di luar DuneScope, jadi temanya dibawa serta.
    final themes = InheritedTheme.capture(from: context, to: overlay.context);
    _entry = OverlayEntry(
      builder: (_) => themes.wrap(
        dune
            ? DuneFabMenuLayer(
                items: widget.items,
                fabCenter: fabCenter,
                hover: _hover,
                reduce: reduce,
              )
            : _MenuLayer(
                items: widget.items,
                rects: _rects,
                hover: _hover,
                reduce: reduce,
              ),
      ),
    );
    overlay.insert(_entry!);
    AppHaptics.press();
  }

  void _onMove(PointerMoveEvent e) {
    _lastPosition = e.position;
    if (!_open) {
      final down = _downAt;
      if (down != null && (e.position - down).distance > kTouchSlop) {
        _holdTimer?.cancel();
      }
      return;
    }
    final index = fabMenuHitIndex(e.position, _rects);
    if (index != _hover.value) {
      _hover.value = index;
      if (index != null) AppHaptics.lift();
    }
  }

  void _onUp(PointerEvent e) {
    _holdTimer?.cancel();
    if (!_open) return;
    final index = fabMenuHitIndex(e.position, _rects);
    _closeMenu();
    if (e is PointerUpEvent && index != null) {
      widget.items[index].onSelected();
    }
  }

  void _closeMenu() {
    _entry?.remove();
    _entry = null;
    _hover.value = null;
  }

  void _tap() {
    if (_suppressTap) {
      _suppressTap = false;
      return;
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: _onUp,
      child: widget.builder(context, _tap),
    );
  }
}

class _MenuLayer extends StatelessWidget {
  const _MenuLayer({
    required this.items,
    required this.rects,
    required this.hover,
    required this.reduce,
  });

  final List<FabMenuItem> items;
  final List<Rect> rects;
  final ValueNotifier<int?> hover;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              builder: (context, t, _) =>
                  ColoredBox(color: AppColors.ink.withValues(alpha: 0.12 * t)),
            ),
          ),
          for (var i = 0; i < items.length; i++)
            Positioned.fromRect(
              rect: rects[i],
              child: _MenuItemView(
                item: items[i],
                index: i,
                count: items.length,
                hover: hover,
                reduce: reduce,
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuItemView extends StatelessWidget {
  const _MenuItemView({
    required this.item,
    required this.index,
    required this.count,
    required this.hover,
    required this.reduce,
  });

  final FabMenuItem item;
  final int index;
  final int count;
  final ValueNotifier<int?> hover;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    // Item paling dekat FAB muncul lebih dulu, jeda 40 ms per item.
    final order = count - 1 - index;
    final base = reduce ? 0 : 200;
    final duration = Duration(milliseconds: base + (reduce ? 0 : order * 40));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
      child: ValueListenableBuilder<int?>(
        valueListenable: hover,
        builder: (context, value, _) {
          final active = value == index;
          final dune = DuneTokens.maybeOf(context);
          return AnimatedScale(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 120),
            scale: active ? 1.04 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: dune != null
                    ? active
                          ? dune.text
                          : duneOpaqueTop(dune)
                    : active
                    ? AppColors.accentSoft
                    : AppColors.card,
                borderRadius: BorderRadius.circular(
                  dune != null
                      ? FabHoldMenuLayout.itemHeight / 2
                      : AppRadius.card,
                ),
                border: Border.all(
                  color: dune == null ? AppColors.line : duneEdgeColor(dune),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x241A2724),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    item.icon,
                    size: 18,
                    color: dune != null
                        ? active
                              ? dune.background
                              : dune.accent
                        : active
                        ? AppColors.accent
                        : AppColors.ink,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: dune == null
                          ? AppText.body(size: 13, weight: FontWeight.w700)
                          : DuneText.body(
                              context,
                              size: 14,
                              weight: FontWeight.w700,
                              color: active ? dune.background : dune.text,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
