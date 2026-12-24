import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// "Geser untuk konfirmasi" (W21 `geser`): pegangan bulat diseret ke ujung
/// kanan. Dilepas sebelum ujung, pegangan kembali dengan pegas pantul dan tidak
/// terjadi apa-apa. Sampai ujung [onConfirmed] dipanggil sekali.
///
/// Bila animasi sistem dimatikan, ketuk dua kali menggantikan geseran.
/// Pembaca layar mendapat aksi ketuk lewat [onAccessibleConfirm].
class DuneSlideConfirm extends StatefulWidget {
  const DuneSlideConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.onAccessibleConfirm,
    this.reducedLabel,
    this.danger = true,
    this.busy = false,
  });

  final String label;
  final VoidCallback onConfirmed;
  final VoidCallback? onAccessibleConfirm;

  /// Tulisan saat animasi sistem mati, misalnya "Ketuk dua kali ...".
  final String? reducedLabel;
  final bool danger;
  final bool busy;

  static const height = 56.0;
  static const handle = 48.0;

  @override
  State<DuneSlideConfirm> createState() => _DuneSlideConfirmState();
}

class _DuneSlideConfirmState extends State<DuneSlideConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _x = AnimationController.unbounded(
    vsync: this,
  );
  double _max = 1;
  bool _done = false;
  bool _passedHalf = false;

  void _update(DragUpdateDetails d) {
    if (widget.busy || _done) return;
    _x.value = (_x.value + d.delta.dx).clamp(0.0, _max);
    final half = _x.value > _max * 0.5;
    if (half != _passedHalf) {
      _passedHalf = half;
      if (half) AppHaptics.tick();
    }
  }

  void _end(DragEndDetails d) {
    if (widget.busy || _done) return;
    if (_x.value >= _max - 2) {
      _confirm();
    } else {
      _passedHalf = false;
      _back(d.velocity.pixelsPerSecond.dx);
    }
  }

  void _back(double velocity) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.value = 0;
      return;
    }
    _x.animateWith(SpringSimulation(DuneSprings.pantul, _x.value, 0, velocity));
  }

  void _confirm() {
    _done = true;
    _x.value = _max;
    AppHaptics.press();
    widget.onConfirmed();
    // Siap dipakai lagi bila pemanggil tidak menutup halaman.
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _done = false;
      _passedHalf = false;
      _back(0);
    });
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final base = widget.danger ? const Color(0xFFB8482A) : tokens.accent;
    return Semantics(
      button: true,
      enabled: !widget.busy,
      label: widget.label,
      onTap: widget.busy
          ? null
          : (widget.onAccessibleConfirm ?? widget.onConfirmed),
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, box) {
            _max = (box.maxWidth - DuneSlideConfirm.handle - 8).clamp(
              1.0,
              double.infinity,
            );
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: _update,
              onHorizontalDragEnd: _end,
              onDoubleTap: reduce && !widget.busy ? _confirm : null,
              child: SizedBox(
                height: DuneSlideConfirm.height,
                child: DecoratedBox(
                  key: const ValueKey('dune-slide-track'),
                  decoration: ShapeDecoration(
                    shape: StadiumBorder(
                      side: BorderSide(color: base.withValues(alpha: 0.6)),
                    ),
                    color: base.withValues(alpha: 0.14),
                  ),
                  child: AnimatedBuilder(
                    animation: _x,
                    builder: (context, _) {
                      final fill = (_x.value / _max).clamp(0.0, 1.0);
                      return Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 40),
                              child: Opacity(
                                opacity: 1 - fill,
                                child: Text(
                                  reduce && widget.reducedLabel != null
                                      ? widget.reducedLabel!
                                      : widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DuneText.body(
                                    context,
                                    size: 15,
                                    weight: FontWeight.w700,
                                    color: tokens.textSoft,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 4 + _x.value,
                            child: Container(
                              key: const ValueKey('dune-slide-handle'),
                              width: DuneSlideConfirm.handle,
                              height: DuneSlideConfirm.handle,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color.lerp(base, Colors.white, 0.25)!,
                                    base,
                                  ],
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x59000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                DuneIcons.kanan,
                                size: 22,
                                color: Color(0xFFFFF1E8),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
