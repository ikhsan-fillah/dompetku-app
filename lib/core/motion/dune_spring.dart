import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Pegas tema Dune ([SpringDescription], massa 1). Alias supaya pemakai tidak
/// perlu mengimpor `physics.dart`.
typedef DuneSpringDescription = SpringDescription;

/// Lima pegas bersama dari prototipe (`proto/gerak/inti.js`, JENIS).
/// Dipakai semua gerak Dune supaya kenyalnya seragam.
abstract final class DuneSprings {
  /// Cepat dan hampir tanpa pantul: tombol kembali ke ukuran semula.
  static const sigap = SpringDescription(
    mass: 1,
    stiffness: 584,
    damping: 48.3,
  );

  /// Halus: perpindahan kartu, garis chip, tulisan berganti.
  static const halus = SpringDescription(
    mass: 1,
    stiffness: 247,
    damping: 28.3,
  );

  /// Lentur: sakelar, lensa pilihan, geser dua tahap.
  static const lentur = SpringDescription(
    mass: 1,
    stiffness: 224,
    damping: 21.5,
  );

  /// Pantul: tombol ditekan lalu dilepas, guncang saat keliru.
  static const pantul = SpringDescription(
    mass: 1,
    stiffness: 187,
    damping: 14.2,
  );

  /// Berat: benda besar, jam pasir dan bejana.
  static const berat = SpringDescription(
    mass: 1,
    stiffness: 103,
    damping: 16.6,
  );

  static const all = [sigap, halus, lentur, pantul, berat];
}

/// Menggerakkan nilai [target] dengan pegas. Bila [target] berubah di tengah
/// jalan, gerak berlanjut dari posisi dan kecepatan sekarang (bisa dipotong).
/// Bila pengguna mematikan animasi sistem, nilai langsung ke [target].
class DuneSpringBuilder extends StatefulWidget {
  const DuneSpringBuilder({
    super.key,
    required this.target,
    required this.builder,
    this.spring = DuneSprings.halus,
    this.initial,
    this.child,
  });

  final double target;

  /// Nilai awal; bila kosong sama dengan [target] (tidak bergerak di awal).
  final double? initial;
  final SpringDescription spring;
  final Widget? child;
  final Widget Function(BuildContext context, double value, Widget? child)
  builder;

  @override
  State<DuneSpringBuilder> createState() => _DuneSpringBuilderState();
}

class _DuneSpringBuilderState extends State<DuneSpringBuilder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduce = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.initial ?? widget.target,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) {
      _jump();
    } else if (!_started) {
      // Nilai awal berbeda dari tujuan: bergerak sejak pertama tampil.
      _started = true;
      if (_controller.value != widget.target) {
        _controller.animateWith(
          SpringSimulation(
            widget.spring,
            _controller.value,
            widget.target,
            _controller.velocity,
          ),
        );
      }
    }
  }

  @override
  void didUpdateWidget(DuneSpringBuilder old) {
    super.didUpdateWidget(old);
    if (old.target == widget.target) return;
    if (_reduce) {
      _jump();
    } else {
      _controller.animateWith(
        SpringSimulation(
          widget.spring,
          _controller.value,
          widget.target,
          _controller.velocity,
        ),
      );
    }
  }

  void _jump() {
    _controller.stop();
    _controller.value = widget.target;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) =>
        widget.builder(context, _controller.value, child),
  );
}
