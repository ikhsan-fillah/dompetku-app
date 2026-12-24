import 'package:flutter/material.dart';

import '../../theme/dune/dune_assets.dart';
import '../../utils/haptics.dart';

/// Jam pasir atau bejana dari 21 bingkai gambar. Saat pertama tampil, isinya
/// bergerak dari [from] ke [value] setelah bingkai yang dilewati siap di
/// memori, jadi tidak berkedip.
class DuneFrames extends StatefulWidget {
  /// Porsi anggaran yang tersisa: pasir turun dari penuh.
  const DuneFrames.hourglass({
    super.key,
    required this.value,
    required this.width,
    required this.semanticLabel,
    this.haptic = false,
  }) : from = 1,
       _path = DuneArt.hourglass,
       _ratio = 818 / 480;

  /// Porsi tabungan yang terisi: air naik dari kosong.
  const DuneFrames.vessel({
    super.key,
    required this.value,
    required this.width,
    required this.semanticLabel,
    this.haptic = false,
  }) : from = 0,
       _path = DuneArt.vessel,
       _ratio = 682 / 400;

  final double value;
  final double width;

  /// Bergetar sekali saat isinya berkurang (pasir terkuras karena belanja).
  final bool haptic;

  /// Null bila angkanya sudah tertulis di sebelah gambar.
  final String? semanticLabel;
  final double from;
  final String Function(double value) _path;
  final double _ratio;

  @override
  State<DuneFrames> createState() => _DuneFramesState();
}

class _DuneFramesState extends State<DuneFrames>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late double _start = widget.from;
  bool _prepared = false;

  /// Menandai persiapan terbaru, supaya yang lama tidak ikut memulai animasi.
  int _run = 0;

  double get _shown =>
      _start +
      (widget.value - _start) *
          Curves.easeInOutCubic.transform(_controller.value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prepared) return;
    _prepared = true;
    _play();
  }

  @override
  void didUpdateWidget(DuneFrames old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    if (widget.haptic && widget.value < old.value) AppHaptics.press();
    _start = old.value * _controller.value + _start * (1 - _controller.value);
    _play();
  }

  Future<void> _play() async {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
      return;
    }
    _controller.value = 0;
    final run = ++_run;
    final paths = {
      for (var i = 0; i <= 20; i++)
        widget._path(_start + (widget.value - _start) * i / 20),
    };
    await Future.wait([
      for (final path in paths) precacheImage(_provider(path), context),
    ]);
    if (mounted && run == _run) _controller.forward();
  }

  ImageProvider _provider(String path) => ResizeImage(
    AssetImage(path),
    width: (widget.width * MediaQuery.devicePixelRatioOf(context)).ceil(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = RepaintBoundary(
      child: SizedBox(
        width: widget.width,
        height: widget.width * widget._ratio,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Image(
            image: _provider(widget._path(_shown)),
            fit: BoxFit.contain,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    final label = widget.semanticLabel;
    return label == null
        ? image
        : Semantics(image: true, label: label, child: image);
  }
}
