import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_press.dart';

/// Memilih tampilan Dune atau klasik untuk halaman masuk. [dune] dibangun di
/// dalam `DuneScope`, jadi boleh memakai `DuneTokens.of`.
class AuthModeSwitch extends StatelessWidget {
  const AuthModeSwitch({super.key, required this.dune, required this.classic});

  final WidgetBuilder dune;
  final WidgetBuilder classic;

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: appearance == Appearance.duneDay
                  ? SystemUiOverlayStyle.dark
                  : SystemUiOverlayStyle.light,
              child: Builder(builder: dune),
            ),
          )
        : Builder(builder: classic),
  );
}

/// Selisih bilah status HP ini dengan bingkai acuan (44 px).
double duneAuthInset(BuildContext context) =>
    math.max(0, MediaQuery.viewPaddingOf(context).top - 44);

/// Latar halaman masuk: gambar [art] pada kotak ([dx], [dy], [width]x[height])
/// di bingkai 390 x 844, lalu bayangan gelap [dim] (0-1) dan pudar ke warna
/// latar di bawah bila [fadeBottom].
class DuneAuthBackdrop extends StatelessWidget {
  const DuneAuthBackdrop({
    super.key,
    required this.art,
    required this.dx,
    required this.dy,
    required this.width,
    required this.height,
    this.dim = 0,
    this.fadeBottom,
  });

  final DuneArt art;
  final double dx;
  final double dy;
  final double width;
  final double height;
  final double dim;

  /// Pudar ke warna latar: titik awal dan titik penuh (0-1 tinggi layar).
  final (double, double)? fadeBottom;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final size = MediaQuery.sizeOf(context);
    final k = size.width / 390;
    final base = tokens.isDay ? tokens.background : const Color(0xFF15100C);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: base),
        Positioned(
          left: dx * k,
          top: dy * k,
          width: width * k,
          height: height * k,
          child: DuneImage(art, isDay: tokens.isDay),
        ),
        if (dim > 0)
          ColoredBox(
            color: (tokens.isDay ? tokens.background : const Color(0xFF1A0F08))
                .withValues(alpha: dim),
          ),
        if (fadeBottom != null)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [fadeBottom!.$1, (fadeBottom!.$1 + fadeBottom!.$2) / 2, fadeBottom!.$2],
                colors: [
                  base.withValues(alpha: 0),
                  base.withValues(alpha: 0.7),
                  base,
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// TALLY berhuruf renggang dan keterangan langkah ("Langkah 1 dari 2").
class DuneAuthBrand extends StatelessWidget {
  const DuneAuthBrand({super.key, required this.step});

  final String step;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'TALLY',
          style: DuneText.brand(size: 15).copyWith(
            color: tokens.text,
            fontWeight: FontWeight.w700,
            letterSpacing: 5.2,
          ),
        ),
        const SizedBox(width: 16),
        Text(
          step,
          style: DuneText.body(
            context,
            size: 13,
            weight: FontWeight.w400,
            color: tokens.isDay ? tokens.textSoft : const Color(0xFFF6DDBB),
          ),
        ),
      ],
    );
  }
}

/// Warna tautan kedua di halaman masuk (rempah yang lebih terang di Malam).
Color duneAuthLink(DuneTokens tokens) =>
    tokens.isDay ? tokens.accent : Color.lerp(tokens.accent, tokens.text, 0.4)!;

/// Hasil memeriksa PIN yang sedang diputar di [DunePinDots].
enum PinOutcome { none, ok, wrong }

/// Enam titik PIN. Terisi satu per satu; [outcome] `ok` membuat titik
/// berombak berurutan (`pinok`), `wrong` membuatnya jatuh satu per satu
/// dari kanan dan kosong kembali sambil bergoyang (`pinno`). Lama gerak ada di
/// [okDuration] dan [wrongDuration]: pemanggil menunggu selama itu sebelum
/// pindah halaman atau mengosongkan isian. Bila animasi sistem mati, titik
/// hanya berganti warna.
class DunePinDots extends StatefulWidget {
  const DunePinDots({
    super.key,
    required this.length,
    required this.filled,
    this.outcome = PinOutcome.none,
  });

  final int length;
  final int filled;
  final PinOutcome outcome;

  static const okDuration = Duration(milliseconds: 650);
  static const wrongDuration = Duration(milliseconds: 620);

  @override
  State<DunePinDots> createState() => _DunePinDotsState();
}

class _DunePinDotsState extends State<DunePinDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void didUpdateWidget(DunePinDots old) {
    super.didUpdateWidget(old);
    if (old.outcome == widget.outcome) return;
    if (widget.outcome == PinOutcome.none) {
      _controller.value = 0;
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) return;
    final ok = widget.outcome == PinOutcome.ok;
    if (ok) {
      AppHaptics.press();
    } else {
      AppHaptics.lift();
    }
    _controller.duration = ok
        ? DunePinDots.okDuration
        : DunePinDots.wrongDuration;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final ok = widget.outcome == PinOutcome.ok;
    final wrong = widget.outcome == PinOutcome.wrong;
    final color = ok
        ? tokens.accent
        : wrong
        ? tokens.danger
        : tokens.text;
    return Semantics(
      label: '${widget.filled} / ${widget.length}',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final shake = wrong && t > 0
              ? math.sin(t * math.pi * 6) * 6 * (1 - t)
              : 0.0;
          return Transform.translate(
            offset: Offset(shake, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  _dot(i, t, tokens, color, ok, wrong),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _dot(
    int i,
    double t,
    DuneTokens tokens,
    Color color,
    bool ok,
    bool wrong,
  ) {
    var filled = i < widget.filled;
    var scale = 1.0;
    var dy = 0.0;
    final n = widget.length;
    if (ok && t > 0) {
      // Ombak: tiap titik membesar lalu kembali, bergiliran dari kiri.
      final local = ((t - i / n * 0.5) / 0.5).clamp(0.0, 1.0);
      scale = 1 + 0.55 * math.sin(local * math.pi);
      dy = -6 * math.sin(local * math.pi);
    } else if (wrong && t > 0) {
      // Jatuh dari kanan: titik paling kanan lebih dulu, lalu kosong.
      final order = n - 1 - i;
      final local = ((t - order / n * 0.45) / 0.45).clamp(0.0, 1.0);
      dy = 14 * Curves.easeIn.transform(local);
      if (local > 0.6) filled = false;
      scale = 1 - 0.25 * local;
    }
    return Transform.translate(
      offset: Offset(0, dy),
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? color : Colors.transparent,
            border: Border.all(
              color: (ok || wrong) && filled
                  ? color
                  : tokens.text.withValues(alpha: 0.6),
              width: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Keypad kaca 74 px: tiga kolom di x 54/158/262, baris di y 368 + 92n.
/// Ketukan membuat riak cincin yang meluas dan memudar (W07 `kunci`).
class DunePinKeypad extends StatelessWidget {
  const DunePinKeypad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final bool enabled;

  static const size = 74.0;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    Widget key(String digit) => _GlassKey(
      label: digit,
      onTap: enabled ? () => onDigit(digit) : null,
    );
    const gap = SizedBox(width: 30);
    return SizedBox(
      width: 282,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ]) ...[
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) gap,
                  key(row[i]),
                ],
              ],
            ),
            const SizedBox(height: 18),
          ],
          Row(
            children: [
              const SizedBox(width: size),
              gap,
              key('0'),
              gap,
              SizedBox(
                width: size,
                height: size,
                child: Semantics(
                  button: true,
                  label: 'Hapus angka'.tr,
                  child: InkResponse(
                    onTap: enabled
                        ? () {
                            AppHaptics.tick();
                            onDelete();
                          }
                        : null,
                    child: Center(
                      child: Icon(
                        DuneIcons.kembali,
                        size: 22,
                        color: tokens.text,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassKey extends StatefulWidget {
  const _GlassKey({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  State<_GlassKey> createState() => _GlassKeyState();
}

class _GlassKeyState extends State<_GlassKey>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  void _tap() {
    AppHaptics.tick();
    if (!MediaQuery.disableAnimationsOf(context)) _ripple.forward(from: 0);
    widget.onTap!();
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: DunePress(
        enabled: widget.onTap != null,
        pressedScale: 0.94,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap == null ? null : _tap,
          child: SizedBox(
            width: DunePinKeypad.size,
            height: DunePinKeypad.size,
            child: CustomPaint(
              painter: _RipplePainter(_ripple, tokens.text),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: tokens.isDay
                        ? [tokens.glassTop, tokens.glassBottom]
                        : const [Color(0x40FFE2BA), Color(0x14FFE2BA)],
                  ),
                  border: Border.all(
                    color: tokens.isDay
                        ? tokens.text.withValues(alpha: 0.18)
                        : tokens.panelRim,
                  ),
                  boxShadow: tokens.isDay
                      ? [
                          BoxShadow(
                            color: tokens.shadow.withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    widget.label,
                    style: DuneText.body(
                      context,
                      size: 28,
                      weight: FontWeight.w500,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  _RipplePainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    final eased = Curves.easeOut.transform(t);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 + 22 * eased,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * (1 - eased) + 0.5
        ..color = color.withValues(alpha: 0.45 * (1 - eased)),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.color != color;
}

/// Halaman PIN Dune (L04 dan L06): bulan di belakang, judul, enam titik,
/// keypad mulai di y 368, dan [footer] di bawah. Posisi mengikuti bingkai
/// 390 x 844.
class DunePinScreen extends StatelessWidget {
  const DunePinScreen({
    super.key,
    required this.title,
    required this.titleTop,
    required this.dotsTop,
    required this.value,
    required this.length,
    required this.onDigit,
    required this.onDelete,
    this.subtitle,
    this.error,
    this.footer,
    this.footerTop = 756,
    this.outcome = PinOutcome.none,
    this.enabled = true,
    this.onBack,
  });

  final String title;
  final double titleTop;
  final double dotsTop;
  final String? subtitle;
  final String? error;
  final String value;
  final int length;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final Widget? footer;
  final double footerTop;
  final PinOutcome outcome;
  final bool enabled;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final inset = duneAuthInset(context);
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DuneAuthBackdrop(
            art: DuneArt.moonrise,
            dx: -115,
            dy: -238,
            width: 620,
            height: 1344,
            dim: 0.5,
            fadeBottom: (0.42, 0.9),
          ),
          Positioned(
            left: 8,
            top: 48 + inset,
            child: IconButton(
              tooltip: 'Kembali'.tr,
              onPressed: onBack ?? Get.back,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(DuneIcons.kembali, size: 22, color: tokens.text),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: titleTop + inset + 4,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: DuneText.title(context, size: 26),
            ),
          ),
          if (subtitle != null)
            Positioned(
              left: 36,
              right: 36,
              top: 184 + inset,
              child: Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  color: tokens.textSoft,
                  height: 1.5,
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: dotsTop + inset - 7,
            child: Center(
              child: DunePinDots(
                length: length,
                filled: value.length,
                outcome: outcome,
              ),
            ),
          ),
          if (error != null)
            Positioned(
              left: 24,
              right: 24,
              top: dotsTop + inset + 22,
              child: Text(
                error!,
                textAlign: TextAlign.center,
                style: DuneText.body(
                  context,
                  size: 13,
                  weight: FontWeight.w600,
                  color: tokens.danger,
                ),
              ),
            ),
          Positioned(
            left: (width - 282) / 2,
            top: 368 + inset,
            child: DunePinKeypad(
              onDigit: onDigit,
              onDelete: onDelete,
              enabled: enabled,
            ),
          ),
          if (footer != null)
            Positioned(
              left: 0,
              right: 0,
              top: footerTop + inset,
              child: Center(child: footer),
            ),
        ],
      ),
    );
  }
}
