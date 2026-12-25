import 'dart:async';

import 'package:flutter/material.dart';

import 'recap_palette.dart';
import 'story_scene.dart';

import '../../../core/theme/app_text.dart';

class StoryCard {
  const StoryCard({
    required this.background,
    required this.foreground,
    required this.child,
    this.scene,
  });

  final Color background;
  final Color foreground;
  final Widget child;

  /// Pemandangan kartu ini di Dune; Tally klasik mengabaikannya.
  final StoryScene? scene;
}

/// Pemutar kartu recap: progress bar, auto-advance per kartu, tap kiri/kanan.
class StoryFrame extends StatefulWidget {
  const StoryFrame({super.key, required this.cards, required this.footer});

  final List<StoryCard> cards;
  final String footer;

  static const cardDuration = Duration(seconds: 6);
  static const _edgeWidth = 110.0;

  /// Tahan selama ini menjeda kartu (seperti cerita di aplikasi sosial).
  static const holdToPause = Duration(milliseconds: 250);

  /// Geser mendatar sejauh ini memindah kartu.
  static const swipeDistance = 50.0;

  @override
  State<StoryFrame> createState() => _StoryFrameState();
}

class _StoryFrameState extends State<StoryFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  int _index = 0;
  Timer? _holdTimer;
  bool _paused = false;

  /// True setelah tahan memicu jeda; ketuk di ujung jangan ikut memindah
  /// kartu saat jari diangkat. Direset pada sentuhan berikutnya.
  bool _suppressTap = false;
  double _dragDx = 0;

  int get _last => widget.cards.length - 1;

  @override
  void initState() {
    super.initState();
    _progress =
        AnimationController(vsync: this, duration: StoryFrame.cardDuration)
          ..addStatusListener(_onStatus)
          ..forward();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _progress.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _index < _last) {
      _show(_index + 1);
    }
  }

  void _show(int index) {
    setState(() => _index = index);
    _progress.forward(from: 0);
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
    _holdTimer = Timer(StoryFrame.holdToPause, () {
      _suppressTap = true;
      _paused = true;
      _progress.stop();
    });
  }

  void _onPointerEnd(PointerEvent _) {
    _holdTimer?.cancel();
    if (!_paused) return;
    _paused = false;
    if (mounted && _index <= _last) _progress.forward();
  }

  void _onDragEnd() {
    final dx = _dragDx;
    _dragDx = 0;
    if (dx <= -StoryFrame.swipeDistance) {
      _suppressTap = false;
      _next();
    } else if (dx >= StoryFrame.swipeDistance) {
      _suppressTap = false;
      _prev();
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.cards[_index];
    final fg = card.foreground;
    final scene = RecapPalette.isDune ? card.scene : null;
    return Scaffold(
      backgroundColor: card.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (scene != null)
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                child: StorySceneBackdrop(
                  key: ValueKey('scene-$_index'),
                  scene: scene,
                  tint: card.background,
                  isDay: RecapPalette.isDay,
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            for (var i = 0; i <= _last; i++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: _Segment(
                                    progress: _progress,
                                    index: i,
                                    current: _index,
                                    color: fg,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: fg),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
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
                        children: [
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                16,
                                24,
                                16,
                              ),
                              child: TweenAnimationBuilder<double>(
                                key: ValueKey(_index),
                                tween: Tween(begin: 0, end: 1),
                                duration: const Duration(milliseconds: 450),
                                curve: Curves.easeOutCubic,
                                child: card.child,
                                builder: (context, value, child) => Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, (1 - value) * 16),
                                    child: child,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: StoryFrame._edgeWidth,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _prev,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            bottom: 0,
                            width: StoryFrame._edgeWidth,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.footer,
                          style: AppText.mono(
                            size: 10.5,
                            color: fg.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                      Text(
                        '${_index + 1} / ${_last + 1}',
                        style: AppText.mono(
                          size: 10.5,
                          color: fg.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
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
  });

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
            ? progress.value
            : 0.0;
        return ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Container(
            height: 3,
            color: color.withValues(alpha: 0.25),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value,
              child: Container(height: 3, color: color),
            ),
          ),
        );
      },
    );
  }
}

abstract final class StoryColors {
  static ({Color bg, Color fg}) get ink =>
      (bg: RecapPalette.ink, fg: RecapPalette.paper);
  static ({Color bg, Color fg}) get paper =>
      (bg: RecapPalette.paper, fg: RecapPalette.ink);
  static ({Color bg, Color fg}) get paper2 =>
      (bg: RecapPalette.paper2, fg: RecapPalette.ink);
  static ({Color bg, Color fg}) get spend =>
      (bg: RecapPalette.spend, fg: RecapPalette.paper);
  static ({Color bg, Color fg}) get earn =>
      (bg: RecapPalette.earn, fg: RecapPalette.paper);
}
