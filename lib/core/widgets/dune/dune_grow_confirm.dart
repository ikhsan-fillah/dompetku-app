import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_press.dart';

/// Rect layar milik [context] (global), untuk tempat konfirmasi mulai tumbuh.
Rect duneRectOf(BuildContext context) {
  final box = context.findRenderObject() as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Konfirmasi yang tumbuh dari tombolnya menjadi kotak 268 × 128 di tengah
/// layar (W09, gerak `asal`), dengan pegas lentur dan getar ringan. Menutup
/// dengan arah sebaliknya. Mengembalikan true bila dikonfirmasi.
///
/// [origin] adalah kotak tombol dalam koordinat layar ([duneRectOf]).
Future<bool> showDuneGrowConfirm(
  BuildContext context, {
  required Rect origin,
  required String title,
  required String confirmLabel,
  String? message,
  String? cancelLabel,
  bool danger = true,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final isDay = DuneTokens.of(context).isDay;
  if (overlay == null) return Future.value(false);
  final result = Completer<bool>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Theme(
      data: isDay ? DuneTheme.day : DuneTheme.night,
      child: Material(
        type: MaterialType.transparency,
        child: _GrowConfirm(
          origin: origin,
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          cancelLabel: cancelLabel ?? 'Batal'.tr,
          danger: danger,
          onDone: (value) {
            if (!result.isCompleted) result.complete(value);
            if (entry.mounted) entry.remove();
          },
        ),
      ),
    ),
  );
  overlay.insert(entry);
  return result.future;
}

class _GrowConfirm extends StatefulWidget {
  const _GrowConfirm({
    required this.origin,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.danger,
    required this.onDone,
  });

  final Rect origin;
  final String title;
  final String? message;
  final String confirmLabel;
  final String cancelLabel;
  final bool danger;
  final ValueChanged<bool> onDone;

  @override
  State<_GrowConfirm> createState() => _GrowConfirmState();
}

class _GrowConfirmState extends State<_GrowConfirm> {
  bool _open = false;
  bool? _answer;

  @override
  void initState() {
    super.initState();
    AppHaptics.lift();
    // Satu bingkai di ukuran tombol dulu, baru tumbuh.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _open = true);
    });
  }

  void _finish(bool value) {
    if (_answer != null) return;
    _answer = value;
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onDone(value);
      return;
    }
    setState(() => _open = false);
    Timer(const Duration(milliseconds: 380), () => widget.onDone(value));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final size = MediaQuery.sizeOf(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final target = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: math.min(268, size.width - 40),
      height: 128,
    );
    return DuneSpringBuilder(
      target: _open || reduce && _answer == null ? 1 : 0,
      initial: reduce ? 1 : 0,
      spring: DuneSprings.lentur,
      builder: (context, v, _) {
        final rect = Rect.lerp(widget.origin, target, v)!;
        final t = v.clamp(0.0, 1.0);
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _finish(false),
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.45 * t),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: Semantics(
                scopesRoute: true,
                namesRoute: true,
                explicitChildNodes: true,
                label: widget.title,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      lerpDouble(widget.origin.height / 2, 28, t)!,
                    ),
                    border: Border.all(color: tokens.panelRim),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.alphaBlend(tokens.glassTop, tokens.background),
                        tokens.background,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.shadow.withValues(alpha: 0.5 * t),
                        blurRadius: 40,
                        spreadRadius: -12,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.center,
                      minWidth: target.width,
                      maxWidth: target.width,
                      minHeight: target.height,
                      maxHeight: target.height,
                      child: Opacity(
                        opacity: ((t - 0.55) / 0.45).clamp(0.0, 1.0),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DuneText.body(
                                  context,
                                  size: 16,
                                  weight: FontWeight.w700,
                                  height: 1.3,
                                ),
                              ),
                              if (widget.message != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    widget.message!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: DuneText.body(
                                      context,
                                      size: 12.5,
                                      height: 1.35,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MiniButton(
                                      label: widget.cancelLabel,
                                      onTap: () => _finish(false),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _MiniButton(
                                      label: widget.confirmLabel,
                                      danger: widget.danger,
                                      primary: !widget.danger,
                                      onTap: () => _finish(true),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.label,
    required this.onTap,
    this.danger = false,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final filled = danger || primary;
    final fill = danger
        ? HSLColor.fromColor(tokens.danger).withLightness(0.32).toColor()
        : tokens.accent;
    return Semantics(
      button: true,
      child: DunePress(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: filled ? fill : null,
              shape: StadiumBorder(
                side: filled
                    ? BorderSide.none
                    : BorderSide(color: tokens.controlRim),
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w700,
                height: 1.2,
                color: danger
                    ? const Color(0xFFFFE9DD)
                    : primary
                    ? const Color(0xFF1A0F08)
                    : tokens.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
