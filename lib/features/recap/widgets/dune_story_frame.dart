import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import 'dune_story_kit.dart';

/// Satu kartu cerita Dune. [builder] menggambar seluruh kartu (gambar,
/// penutup, dan isi) dalam bingkai penuh; kepala (garis kemajuan, judul,
/// tombol tutup) digambar bingkai di atasnya.
class DuneStoryCard {
  const DuneStoryCard({
    required this.builder,
    this.auto = true,
    this.fixedDay = false,
    this.bottomHold = 0,
    this.edge = 110,
  });

  final WidgetBuilder builder;

  /// False: kartu menunggu pengguna (sampul yang disobek, kartu dengan tombol).
  final bool auto;

  /// Gambarnya terang di kedua tema, jadi kepala memakai tinta gelap.
  final bool fixedDay;

  /// Tinggi dari bawah yang bebas dari zona ketuk tepi (untuk tombol).
  final double bottomHold;

  /// Lebar zona ketuk di tepi kiri dan kanan (pindah kartu). Kartu yang
  /// punya gerak mendatar di dalamnya memakai zona sempit.
  final double edge;
}

/// Kendali bingkai untuk kartu di dalamnya.
class DuneStoryScope extends InheritedWidget {
  const DuneStoryScope({
    super.key,
    required this.next,
    required this.index,
    required super.child,
  });

  final VoidCallback next;
  final int index;

  static DuneStoryScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DuneStoryScope>();

  @override
  bool updateShouldNotify(DuneStoryScope old) => old.index != index;
}

/// Pemutar kartu Rekap bertema Dune: garis kemajuan, judul "Rekap ...",
/// tombol tutup bulat, ketuk tepi kiri/kanan, geser, tahan untuk jeda, dan
/// pindah sendiri tiap 6 detik pada kartu yang boleh. Letak menurut
/// `ukuran/DuneRekap*.md` (bingkai 390 × 844).
class DuneStoryFrame extends StatefulWidget {
  const DuneStoryFrame({
    super.key,
    required this.cards,
    required this.label,
    this.initialIndex = 0,
    this.autoAdvance = true,
  });

  final List<DuneStoryCard> cards;

  /// Judul di kiri atas, mis. "Rekap November".
  final String label;
  final int initialIndex;
  final bool autoAdvance;

  static const cardDuration = Duration(seconds: 6);
  static const holdToPause = Duration(milliseconds: 250);
  static const swipeDistance = 50.0;

  @override
  State<DuneStoryFrame> createState() => _DuneStoryFrameState();
}

class _DuneStoryFrameState extends State<DuneStoryFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  late int _index = widget.initialIndex.clamp(0, widget.cards.length - 1);
  Timer? _holdTimer;
  bool _paused = false;
  bool _suppressTap = false;
  double _dragDx = 0;

  int get _last => widget.cards.length - 1;
  DuneStoryCard get _card => widget.cards[_index];

  @override
  void initState() {
    super.initState();
    _progress =
        AnimationController(vsync: this, duration: DuneStoryFrame.cardDuration)
          ..addStatusListener(_onStatus);
    _restart();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _progress.dispose();
    super.dispose();
  }

  void _restart() {
    if (widget.autoAdvance && _card.auto) {
      _progress.forward(from: 0);
    } else {
      _progress.value = 0;
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _index < _last) {
      _show(_index + 1);
    }
  }

  void _show(int index) {
    if (index == _index) return;
    AppHaptics.tick();
    setState(() => _index = index);
    _restart();
  }

  void _next() {
    if (_suppressTap) return;
    if (_index < _last) _show(_index + 1);
  }

  void _prev() {
    if (_suppressTap) return;
    if (_index > 0) _show(_index - 1);
  }

  void _onPointerDown(PointerDownEvent _) {
    _suppressTap = false;
    _holdTimer?.cancel();
    _holdTimer = Timer(DuneStoryFrame.holdToPause, () {
      _suppressTap = true;
      _paused = true;
      _progress.stop();
    });
  }

  void _onPointerEnd(PointerEvent _) {
    _holdTimer?.cancel();
    if (!_paused) return;
    _paused = false;
    if (mounted && widget.autoAdvance && _card.auto && _index <= _last) {
      _progress.forward();
    }
  }

  void _onDragEnd() {
    final dx = _dragDx;
    _dragDx = 0;
    if (dx <= -DuneStoryFrame.swipeDistance) {
      _suppressTap = false;
      _next();
    } else if (dx >= DuneStoryFrame.swipeDistance) {
      _suppressTap = false;
      _prev();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context, fixedDay: _card.fixedDay);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Geser dan tahan untuk jeda ada di induk kartu, jadi gerak di dalam
          // kartu (grafik, koin) menang bila ada yang sama.
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: _onPointerDown,
              onPointerUp: _onPointerEnd,
              onPointerCancel: _onPointerEnd,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) => _dragDx = 0,
                onHorizontalDragUpdate: (d) => _dragDx += d.delta.dx,
                onHorizontalDragEnd: (_) => _onDragEnd(),
                onHorizontalDragCancel: () => _dragDx = 0,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedSwitcher(
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                      layoutBuilder: (current, previous) => Stack(
                        fit: StackFit.expand,
                        children: [...previous, ?current],
                      ),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: KeyedSubtree(
                        key: ValueKey(_index),
                        child: DuneStoryScope(
                          index: _index,
                          next: _next,
                          child: Builder(builder: _card.builder),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 108 + m.inset,
                      bottom: _card.bottomHold,
                      width: _card.edge,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _prev,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 108 + m.inset,
                      bottom: _card.bottomHold,
                      width: _card.edge,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Garis kemajuan.
          Positioned(
            left: 16,
            right: 16,
            top: 48 + m.inset,
            height: 3,
            child: Row(
              children: [
                for (var i = 0; i <= _last; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                      child: _Segment(
                        progress: _progress,
                        index: i,
                        current: _index,
                        color: ink.text,
                        idleFull: !(widget.autoAdvance && _card.auto),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          m.at(
            x: 24,
            y: 73,
            h: 23,
            w: 250,
            child: Semantics(
              header: true,
              child: Text(
                widget.label,
                maxLines: 1,
                style: ink.body(
                  context,
                  size: 15,
                  weight: FontWeight.w700,
                  lineHeight: 23,
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 62 + m.inset,
            width: 46,
            height: 46,
            child: _CloseButton(ink: ink),
          ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.ink});

  final StoryInk ink;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tutup rekap'.tr,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.tick();
          Navigator.of(context).maybePop();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: ink.isDay
                  ? const [Color(0xB3FFF8EC), Color(0x80FFF1DC)]
                  : const [Color(0x991F120B), Color(0x99140A04)],
            ),
            border: Border.all(
              color: ink.isDay
                  ? const Color(0x59FFFFFF)
                  : const Color(0x33FFE2BA),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(DuneIcons.tutup, size: 22, color: ink.text),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.progress,
    required this.index,
    required this.current,
    required this.color,
    required this.idleFull,
  });

  final bool idleFull;
  final Animation<double> progress;
  final int index;
  final int current;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final value = index < current
            ? 1.0
            : index == current
            ? (idleFull ? 1.0 : progress.value)
            : 0.0;
        return ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Container(
            height: 3,
            color: color.withValues(alpha: 0.25),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value,
              child: Container(height: 3, color: color.withValues(alpha: 0.9)),
            ),
          ),
        );
      },
    );
  }
}
