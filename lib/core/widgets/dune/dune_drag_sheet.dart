import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_page.dart';
import 'dune_recede.dart';
import 'dune_scene.dart';
import 'dune_sheet.dart';

/// Lembar bawah Dune yang bisa ditarik turun (W09, gerak `tarik`).
///
/// - Halaman di belakang mundur lewat [DuneRecede] selama lembar terbuka.
/// - Ditarik turun lebih dari 32% tingginya, atau lebih cepat dari 700
///   piksel/detik: tertutup. Kurang dari itu kembali dengan pegas pantul.
/// - [scene] memasang gambar pemandangan penuh di belakang lembar (dipakai
///   Urutkan, Periode, Tanggal). Tanpa [scene] hanya tirai gelap.
/// - [startY] memaksa lembar mulai di y itu (bingkai 390 × 844); null memakai
///   tinggi isinya.
/// - [onWillClose] bisa menahan penutupan, misalnya untuk isian yang belum
///   disimpan: kembalikan false untuk membatalkan.
Future<T?> showDuneDragSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  DuneScene? scene,
  double? startY,
  bool translucent = false,
  Future<bool> Function()? onWillClose,
  T? dismissResult,
}) {
  final isDay = DuneTokens.of(context).isDay;
  final theme = isDay ? DuneTheme.day : DuneTheme.night;
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showGeneralDialog<T>(
    context: context,
    barrierLabel: 'Tutup',
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: reduce
        ? Duration.zero
        : const Duration(milliseconds: 380),
    pageBuilder: (sheetContext, animation, _) => Theme(
      data: theme,
      child: Material(
        type: MaterialType.transparency,
        child: _DragSheet<T>(
          animation: animation,
          scene: scene,
          startY: startY,
          translucent: translucent,
          onWillClose: onWillClose,
          dismissResult: dismissResult,
          builder: builder,
        ),
      ),
    ),
  );
}

class _DragSheet<T> extends StatefulWidget {
  const _DragSheet({
    required this.animation,
    required this.scene,
    required this.startY,
    required this.translucent,
    required this.onWillClose,
    required this.dismissResult,
    required this.builder,
  });

  final Animation<double> animation;
  final DuneScene? scene;
  final double? startY;
  final bool translucent;
  final Future<bool> Function()? onWillClose;
  final T? dismissResult;
  final WidgetBuilder builder;

  @override
  State<_DragSheet<T>> createState() => _DragSheetState<T>();
}

class _DragSheetState<T> extends State<_DragSheet<T>>
    with SingleTickerProviderStateMixin {
  /// Tarikan dalam piksel (0 = diam di tempat). Tanpa batas supaya pegas bisa
  /// melewati nol.
  late final AnimationController _drag = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );
  double _height = 1;
  bool _closing = false;
  bool _passedFar = false;

  @override
  void initState() {
    super.initState();
    widget.animation.addListener(_sync);
    _drag.addListener(_sync);
    // Setelah bingkai pertama: notifier dibaca oleh pohon yang sedang dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  @override
  void dispose() {
    widget.animation.removeListener(_sync);
    _drag.dispose();
    // Setelah bingkai ini: dispose bisa terjadi saat membangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DuneRecede.progress.value = 0;
    });
    super.dispose();
  }

  void _sync() {
    final pulled = (_drag.value / _height).clamp(0.0, 1.0);
    DuneRecede.progress.value =
        widget.animation.value.clamp(0.0, 1.0) * (1 - pulled);
  }

  Future<void> _close() async {
    if (_closing) return;
    final guard = widget.onWillClose;
    if (guard != null && !await guard()) {
      if (mounted) _springBack(0);
      return;
    }
    if (!mounted) return;
    _closing = true;
    Navigator.of(context).pop(widget.dismissResult);
  }

  void _springBack(double velocity) {
    _drag.animateWith(
      SpringSimulation(DuneSprings.pantul, _drag.value, 0, velocity),
    );
  }

  void _update(DragUpdateDetails details) {
    // Sedikit tertahan bila ditarik ke atas, seperti karet.
    final next = _drag.value + details.delta.dy;
    _drag.value = next < 0 ? next * 0.25 : next;
    final far = _drag.value > _height * 0.32;
    if (far != _passedFar) {
      _passedFar = far;
      AppHaptics.tick();
    }
  }

  void _end(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond.dy;
    if (_drag.value > _height * 0.32 || velocity > 700) {
      _close();
    } else {
      _springBack(velocity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final mq = MediaQuery.of(context);
    final reduce = mq.disableAnimations;
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final curved = CurvedAnimation(
      parent: widget.animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final startY = widget.startY;
    Widget sheet = DuneSheetSurface(
      translucent: widget.translucent,
      warm: widget.scene != null && !widget.translucent,
      child: widget.builder(context),
    );
    if (startY != null) {
      sheet = SizedBox(
        height: mq.size.height - (startY + inset),
        width: double.infinity,
        child: sheet,
      );
    }
    final scene = widget.scene;
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: curved,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: scene == null
                ? ColoredBox(
                    color: tokens.isDay
                        ? const Color(0x66100A06)
                        : const Color(0xA6100A06),
                  )
                : DuneBackdrop(scene: scene),
          ),
        ),
        AnimatedBuilder(
          animation: Listenable.merge([curved, _drag]),
          builder: (context, child) {
            final slide = reduce ? 0.0 : (1 - curved.value) * _height;
            return Transform.translate(
              offset: Offset(0, slide + _drag.value),
              child: child,
            );
          },
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _Measure(
              onHeight: (h) => _height = math.max(1, h),
              child: Padding(
                padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragUpdate: _update,
                  onVerticalDragEnd: _end,
                  child: sheet,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Measure extends SingleChildRenderObjectWidget {
  const _Measure({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasure(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasure renderObject) {
    renderObject.onHeight = onHeight;
  }
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}

/// Isi lembar tarik yang mengisi tinggi lembar (`Spacer` mendorong tombol ke
/// bawah) tetapi bisa digulir bila layar pendek atau teks diperbesar, supaya
/// tidak meluap. [padding] dikurangkan dari tinggi minimum.
class DuneSheetBody extends StatelessWidget {
  const DuneSheetBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.only(top: 8, bottom: 32),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      padding: padding,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: box.hasBoundedHeight
              ? (box.maxHeight - padding.vertical).clamp(0.0, double.infinity)
              : 0,
        ),
        child: IntrinsicHeight(child: child),
      ),
    ),
  );
}
