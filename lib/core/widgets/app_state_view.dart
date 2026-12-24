import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/dune/dune_assets.dart';
import '../theme/dune/dune_icons.dart';
import '../theme/dune/dune_theme.dart';
import '../theme/dune/dune_tokens.dart';
import '../theme/skin.dart';
import 'app_button.dart';
import 'dune/dune_button.dart';

class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Center(
      child: CircularProgressIndicator(
        color: skin.isDune ? skin.accent : skin.ink,
        strokeWidth: 2,
      ),
    );
  }
}

class AppEmptyView extends StatefulWidget {
  const AppEmptyView({
    super.key,
    required this.message,
    this.title,
    this.icon = LucideIcons.inbox,
    this.action,
  });

  final String message;
  final String? title;
  final IconData icon;
  final Widget? action;

  @override
  State<AppEmptyView> createState() => _AppEmptyViewState();
}

class _AppEmptyViewState extends State<AppEmptyView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _draw.value = 1;
    } else {
      _draw.forward();
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final action = widget.action;
    final skin = Skin.of(context);
    final stroke = skin.isDune ? skin.accent : skin.ink;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ukuran dan isi kotak tetap; garis tepinya digambar sekali dan
            // ikon muncul sesudahnya.
            AnimatedBuilder(
              animation: _draw,
              builder: (context, child) => CustomPaint(
                foregroundPainter: _DrawnOutlinePainter(
                  color: stroke,
                  progress: Curves.easeInOut.transform(
                    (_draw.value / 0.75).clamp(0.0, 1.0),
                  ),
                ),
                child: child,
              ),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: skin.well,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AnimatedBuilder(
                  animation: _draw,
                  builder: (context, _) => Opacity(
                    opacity: ((_draw.value - 0.5) / 0.5).clamp(0.0, 1.0),
                    child: Icon(widget.icon, color: stroke, size: 28),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (title != null) ...[
              Text(
                title,
                textAlign: TextAlign.center,
                style: skin.body(context, size: 14, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: skin.body(context, size: 12.5, color: skin.ink2),
            ),
            if (action != null) ...[const SizedBox(height: 14), action],
          ],
        ),
      ),
    );
  }
}

/// Menggambar garis tepi kotak ikon sebesar [progress] (0..1) panjangnya.
class _DrawnOutlinePainter extends CustomPainter {
  const _DrawnOutlinePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_DrawnOutlinePainter old) =>
      old.progress != progress || old.color != color;
}

class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (DuneTokens.maybeOf(context) != null) {
      return _DuneErrorView(message: message, onRetry: onRetry);
    }
    return _classic(context);
  }

  Widget _classic(BuildContext context) => AppEmptyView(
    icon: LucideIcons.triangleAlert,
    title: 'Terjadi kendala'.tr,
    message: message,
    action: AppButton(
      label: 'Coba lagi'.tr,
      icon: LucideIcons.download,
      kind: AppButtonKind.soft,
      expand: false,
      onPressed: onRetry,
    ),
  );
}

/// Gagal memuat bergaya Dune (L59): jam pasir kosong terguling 84 derajat,
/// judul besar, dan tombol Coba lagi. Latar dan judul halaman dipegang
/// halaman pemanggil.
class _DuneErrorView extends StatelessWidget {
  const _DuneErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: 240,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: reduce ? 84 : 0, end: 84),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutBack,
                    builder: (context, degrees, child) => Transform.rotate(
                      angle: degrees * 3.1415926535 / 180,
                      child: child,
                    ),
                    child: Image.asset(
                      DuneArt.hourglass(0),
                      width: 240,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: DuneText.title(context, size: 26),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: 152,
              child: DuneButton(
                label: 'Coba lagi'.tr,
                icon: DuneIcons.pulihkan,
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
