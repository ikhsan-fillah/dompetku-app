import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_press.dart';

/// Ikon kabar Dune menurut jenisnya (lihat `ToastKind` di `AppToast`).
enum DuneIslandKind { success, error, info, undo }

/// Kabar pulau (W13, gerak `pulau`): pil gelap 108 × 30 di atas layar mekar
/// menjadi 350 × 66 dengan pegas pantul untuk lebar dan lentur untuk tinggi,
/// isinya muncul menyusul, lalu menciut lagi. Bisa diusap ke atas untuk
/// menutup. Tanpa gerak: langsung terbuka dan tertutup.
class DuneIsland extends StatefulWidget {
  const DuneIsland({
    super.key,
    required this.title,
    required this.message,
    required this.kind,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.onDismissed,
  });

  final String title;
  final String? message;
  final DuneIslandKind kind;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDismissed;

  static const _collapsedWidth = 108.0;
  static const _collapsedHeight = 30.0;
  static const _openWidth = 350.0;
  static const _openHeight = 66.0;

  @override
  State<DuneIsland> createState() => _DuneIslandState();
}

class _DuneIslandState extends State<DuneIsland>
    with TickerProviderStateMixin {
  bool _open = false;
  bool _content = false;
  bool _closing = false;
  double _drag = 0;

  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final AnimationController _delay = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 100),
  );
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );

  @override
  void initState() {
    super.initState();
    _life.addStatusListener((status) {
      if (status == AnimationStatus.completed) _close();
    });
    _delay.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && !_closing) {
        setState(() => _content = true);
      }
    });
    _exit.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDismissed();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppHaptics.press();
      setState(() => _open = true);
      _delay.forward();
      _life.forward();
    });
  }

  @override
  void dispose() {
    _life.dispose();
    _delay.dispose();
    _exit.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    _life.stop();
    setState(() {
      _content = false;
      _open = false;
    });
    _exit.forward();
  }

  IconData get _icon => switch (widget.kind) {
    DuneIslandKind.success => DuneIcons.centang,
    DuneIslandKind.error => DuneIcons.peringatan,
    DuneIslandKind.info => DuneIcons.notif,
    DuneIslandKind.undo => DuneIcons.hapus,
  };

  @override
  Widget build(BuildContext context) {
    // Pulau selalu gelap, juga di Siang, seperti pil kamera.
    final dark = DuneTokens.night;
    final media = MediaQuery.of(context);
    final inset = (media.padding.top - 44).clamp(0.0, 200.0);
    final openWidth = (media.size.width - 28).clamp(
      DuneIsland._collapsedWidth,
      DuneIsland._openWidth,
    );
    final surface = Color.lerp(dark.background, const Color(0xFF000000), 0.45)!;
    return Positioned(
      left: 0,
      right: 0,
      top: 12 + inset,
      child: Semantics(
        liveRegion: true,
        container: true,
        label: widget.message == null
            ? widget.title
            : '${widget.title}. ${widget.message}',
        child: Align(
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onVerticalDragStart: (_) => _drag = 0,
            onVerticalDragUpdate: (d) => _drag += d.delta.dy,
            onVerticalDragEnd: (d) {
              if (_drag < -10 || (d.primaryVelocity ?? 0) < -200) _close();
            },
            child: DuneSpringBuilder(
              target: _open ? openWidth : DuneIsland._collapsedWidth,
              initial: DuneIsland._collapsedWidth,
              spring: DuneSprings.pantul,
              builder: (context, width, _) => DuneSpringBuilder(
                target: _open
                    ? DuneIsland._openHeight
                    : DuneIsland._collapsedHeight,
                initial: DuneIsland._collapsedHeight,
                spring: DuneSprings.lentur,
                builder: (context, height, _) {
                  final w = width.clamp(60.0, 420.0);
                  final h = height.clamp(20.0, 90.0);
                  return Container(
                    width: w,
                    height: h,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular((h / 2).clamp(0, 30)),
                      boxShadow: [
                        BoxShadow(
                          color: dark.panelRim,
                          spreadRadius: _open ? 1 : 0.5,
                        ),
                        if (_open)
                          const BoxShadow(
                            color: Color(0xB3000000),
                            blurRadius: 34,
                            spreadRadius: -12,
                            offset: Offset(0, 18),
                          ),
                      ],
                    ),
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      minWidth: openWidth,
                      maxWidth: openWidth,
                      minHeight: DuneIsland._openHeight,
                      maxHeight: DuneIsland._openHeight,
                      child: DuneSpringBuilder(
                        target: _content ? 1 : 0,
                        spring: _content
                            ? DuneSprings.halus
                            : DuneSprings.sigap,
                        builder: (context, o, child) => Opacity(
                          opacity: o.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: 0.86 + 0.14 * o.clamp(0.0, 1.0),
                            child: child,
                          ),
                        ),
                        child: _content || _open
                            ? _body(context, dark)
                            : const SizedBox.shrink(),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, DuneTokens dark) {
    final hasAction = widget.actionLabel != null && widget.onAction != null;
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
        child: Row(
          children: [
            Icon(_icon, size: 22, color: dark.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.body(
                      context,
                      size: 14,
                      weight: FontWeight.w700,
                      color: dark.text,
                      height: 1.3,
                    ),
                  ),
                  if (widget.message != null)
                    Text(
                      widget.message!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w400,
                        color: dark.textSoft,
                        height: 1.3,
                      ),
                    ),
                ],
              ),
            ),
            if (hasAction)
              Semantics(
                button: true,
                child: DunePress(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      AppHaptics.tick();
                      widget.onAction!();
                      _close();
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 44,
                        minWidth: 44,
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            widget.actionLabel!,
                            style: DuneText.body(
                              context,
                              size: 14,
                              weight: FontWeight.w800,
                              color: dark.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              Semantics(
                button: true,
                label: 'Tutup'.tr,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _close,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      DuneIcons.tutup,
                      size: 16,
                      color: dark.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
