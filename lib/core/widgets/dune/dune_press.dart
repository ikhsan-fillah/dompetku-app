import 'package:flutter/material.dart';

import '../../motion/dune_spring.dart';

/// Membuat tombol terasa ditekan: mengecil ke [pressedScale] saat jari turun
/// dan kembali dengan pegas pantul saat jari naik atau bergeser keluar.
///
/// Lapisan ini hanya menggerakkan gambar. Ketukan tetap ditangani anak
/// (mis. `InkWell`) atau [onTap] bila diberikan. Tombol nonaktif tidak
/// bergerak, dan bila pengguna mematikan animasi sistem tidak ada gerak sama
/// sekali (warna tombol tetap yang memberi tahu).
class DunePress extends StatefulWidget {
  const DunePress({
    super.key,
    required this.child,
    this.onTap,
    this.enabled,
    this.pressedScale = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Bila kosong: aktif bila [onTap] ada.
  final bool? enabled;
  final double pressedScale;

  @override
  State<DunePress> createState() => _DunePressState();
}

class _DunePressState extends State<DunePress> {
  bool _down = false;

  bool get _enabled => widget.enabled ?? widget.onTap != null;

  void _set(bool down) {
    if (_down == down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final pressed = _enabled && _down && !reduce;
    Widget result = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: DuneSpringBuilder(
        target: pressed ? 1 : 0,
        spring: DuneSprings.pantul,
        child: widget.child,
        builder: (context, value, child) => Transform.scale(
          scale: 1 - (1 - widget.pressedScale) * value,
          child: child,
        ),
      ),
    );
    if (widget.onTap != null) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: result,
      );
    }
    return result;
  }
}
