import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/shared_prefs_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Petunjuk sekali saja: bayangan jari menahan tombol tambah lalu bergeser ke
/// atas, supaya pengguna tahu tombol itu bisa ditahan. Hilang seketika bila
/// layar disentuh. Letakkan di atas FAB; widget ini tidak menangkap sentuhan.
class FabHoldHint extends StatefulWidget {
  const FabHoldHint({
    super.key,
    this.enabled = true,
    this.delay = const Duration(milliseconds: 1600),
    this.wasSeen,
    this.markSeen,
  });

  /// False menahan petunjuk (mis. bukan di tab Beranda).
  final bool enabled;
  final Duration delay;

  /// Pengganti pembacaan/penulisan flag, untuk test.
  final Future<bool> Function()? wasSeen;
  final Future<void> Function()? markSeen;

  static const Duration playDuration = Duration(milliseconds: 3200);

  @override
  State<FabHoldHint> createState() => _FabHoldHintState();
}

class _FabHoldHintState extends State<FabHoldHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: FabHoldHint.playDuration,
  );
  Timer? _timer;
  bool _checked = false;
  bool _visible = false;
  bool _done = false;
  bool _routed = false;

  @override
  void initState() {
    super.initState();
    _maybeSchedule();
  }

  @override
  void didUpdateWidget(covariant FabHoldHint old) {
    super.didUpdateWidget(old);
    if (widget.enabled && !old.enabled) _maybeSchedule();
    if (!widget.enabled && old.enabled) _stop();
  }

  Future<void> _maybeSchedule() async {
    if (_checked || _done || !widget.enabled) return;
    _checked = true;
    final seen = await (widget.wasSeen ?? _prefsSeen)();
    if (!mounted) return;
    if (seen) {
      _done = true;
      return;
    }
    _timer = Timer(widget.delay, _start);
  }

  Future<bool> _prefsSeen() async {
    try {
      return await SharedPrefsService().getFabHintSeen();
    } catch (_) {
      return true; // Tanpa penyimpanan lebih baik tidak menampilkan.
    }
  }

  Future<void> _persistSeen() async {
    try {
      await (widget.markSeen ?? () => SharedPrefsService().setFabHintSeen())();
    } catch (_) {}
  }

  void _start() {
    if (!mounted || !widget.enabled || _done) return;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _done = true;
      unawaited(_persistSeen());
      return;
    }
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _routed = true;
    setState(() => _visible = true);
    unawaited(_persistSeen());
    _c.forward().whenComplete(_stop);
  }

  void _onPointer(PointerEvent e) {
    if (e is PointerDownEvent) _stop();
  }

  void _unroute() {
    if (!_routed) return;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _routed = false;
  }

  void _stop() {
    _timer?.cancel();
    _unroute();
    _c.stop();
    _done = true;
    if (mounted && _visible) setState(() => _visible = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _unroute();
    _c.dispose();
    super.dispose();
  }

  // Fase: masuk, menekan, menahan, bergeser ke atas, menahan, keluar.
  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final fadeIn = _seg(t, 0, 0.12);
          final fadeOut = 1 - _seg(t, 0.9, 1);
          final press = Curves.easeOut.transform(_seg(t, 0.12, 0.26));
          final move = Curves.easeInOut.transform(_seg(t, 0.5, 0.74));
          final opacity = fadeIn * fadeOut;
          return SizedBox(
            width: 0,
            height: AppSpacing.fabSize,
            child: OverflowBox(
              minWidth: 0,
              minHeight: 0,
              maxWidth: 220,
              maxHeight: 220,
              alignment: Alignment.bottomCenter,
              child: Opacity(
                opacity: opacity,
                // Jari berpusat di FAB (38 px di dalam 56 px).
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Text(
                          'Tahan lalu geser ke atas'.tr,
                          style: AppText.body(
                            size: 11.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(height: 40 + 40 * move),
                      Transform.translate(
                        offset: Offset(0, -64 * move),
                        child: Transform.scale(
                          scale: 1 - 0.18 * press,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.ink.withValues(alpha: 0.22),
                              border: Border.all(
                                color: AppColors.ink.withValues(alpha: 0.5),
                                width: 1.5,
                              ),
                            ),
                          ),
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
