import 'dart:async';
import '../../../core/widgets/dune/dune_motion.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../services/receipt_image_picker.dart';
import '../services/receipt_sight.dart';
import '../services/scan_camera.dart';
import '../../../core/widgets/dune/dune_surface.dart';

/// Hasil layar Pindai struk Dune.
enum DuneScanResult {
  /// Foto diambil; [DuneScanOutcome.path] berisi berkasnya.
  captured,

  /// Ditutup tanpa foto: kembali ke Catat dengan isian utuh.
  cancelled,

  /// Kamera tidak bisa dibuka (izin ditolak, tanpa kamera): pemanggil
  /// memakai pemindai lama dengan pesan kesalahan yang sama.
  fallback,
}

class DuneScanOutcome {
  const DuneScanOutcome(this.result, [this.path]);

  final DuneScanResult result;
  final String? path;
}

/// Pabrik kamera layar Pindai; diganti di tes dan render.
@visibleForTesting
ScanCamera Function() duneScanCameraFactory = DeviceScanCamera.new;

/// Membuka layar Pindai struk Dune (L10) di atas halaman sekarang.
Future<DuneScanOutcome> showDuneScanner(
  BuildContext context, {
  Future<String?> Function()? pickGallery,
}) async {
  final theme = Theme.of(context);
  final outcome = await Navigator.of(context).push<DuneScanOutcome>(
    duneRoute<DuneScanOutcome>(
      () => Theme(
        data: theme,
        child: DuneScanPage(
          camera: duneScanCameraFactory(),
          pickGallery:
              pickGallery ??
              () => DeviceReceiptImagePicker().pick(ReceiptImageSource.gallery),
        ),
      ),
    ),
  );
  return outcome ?? const DuneScanOutcome(DuneScanResult.cancelled);
}

// Warna tetap: layar ini berdiri di atas kamera, sama di Malam dan Siang.
const _ink = Color(0xFFF1E6D2);
const _soft = Color(0xFFD9C2A2);
const _scrim = Color(0xFF1F120B);
const _dark = Color(0xFF140E0A);
const _amber = Color(0xFFF9BE7C);

/// Pindai struk bertema Dune (L10): pratinjau kamera, bingkai sudut amber,
/// tutup, galeri, lampu kilat, rana, dan "Isi sendiri". Foto otomatis hanya
/// bila kamera benar-benar mendeteksi struk ([ScanCamera.autoDetect]);
/// selain itu rana manual dan kalimat pendukungnya mengatakan hal itu.
class DuneScanPage extends StatefulWidget {
  const DuneScanPage({
    super.key,
    required this.camera,
    required this.pickGallery,
  });

  final ScanCamera camera;
  final Future<String?> Function() pickGallery;

  @override
  State<DuneScanPage> createState() => _DuneScanPageState();
}

class _DuneScanPageState extends State<DuneScanPage>
    with WidgetsBindingObserver {
  bool _taking = false;
  bool _picking = false;
  bool _done = false;

  ScanCamera get _camera => widget.camera;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Penyesuaian putaran gambar untuk deteksi mengandaikan layar tegak.
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
    _camera.addListener(_onCamera);
    unawaited(_camera.start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera
      ..removeListener(_onCamera)
      ..dispose();
    unawaited(SystemChrome.setPreferredOrientations(DeviceOrientation.values));
    super.dispose();
  }

  void _onCamera() {
    if (!mounted || _done) return;
    if (_camera.state == ScanCameraState.failed) {
      _finish(const DuneScanOutcome(DuneScanResult.fallback));
      return;
    }
    if (_camera.autoDetect &&
        _camera.sight == ReceiptSight.steady &&
        !_taking) {
      unawaited(_shoot(automatic: true));
    }
    setState(() {});
  }

  void _finish(DuneScanOutcome outcome) {
    if (_done) return;
    _done = true;
    Navigator.of(context).pop(outcome);
  }

  Future<void> _shoot({bool automatic = false}) async {
    if (_taking || _done) return;
    _taking = true;
    if (automatic) {
      AppHaptics.tick();
    } else {
      AppHaptics.press();
    }
    final path = await _camera.capture();
    if (!mounted) return;
    if (path == null) {
      _taking = false;
      AppToast.show(
        context: context,
        title: 'Tidak dapat membuka kamera atau galeri.'.tr,
        kind: ToastKind.error,
      );
      return;
    }
    _finish(DuneScanOutcome(DuneScanResult.captured, path));
  }

  Future<void> _gallery() async {
    if (_taking || _done) return;
    AppHaptics.tick();
    // Galeri membawa aplikasi ke latar sebentar; itu bukan alasan menutup.
    _picking = true;
    try {
      final path = await widget.pickGallery();
      _picking = false;
      if (!mounted || path == null) return;
      _finish(DuneScanOutcome(DuneScanResult.captured, path));
    } catch (_) {
      _picking = false;
      if (!mounted) return;
      AppToast.show(
        context: context,
        title: 'Tidak dapat membuka kamera atau galeri.'.tr,
        kind: ToastKind.error,
      );
    }
  }

  void _close() {
    AppHaptics.tick();
    _finish(const DuneScanOutcome(DuneScanResult.cancelled));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kamera dilepas oleh sistem saat aplikasi ke latar; kembali ke Catat
    // dan biarkan pengguna membuka pemindai lagi.
    if (state == AppLifecycleState.paused && !_taking && !_picking) _close();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final mq = MediaQuery.of(context);
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final bottomInset = math.max(0.0, mq.viewPadding.bottom - 10);
    final auto = _camera.autoDetect;
    final steady = auto && _camera.sight == ReceiptSight.steady;
    final (title, hint) = steady
        ? (
            'Struk terlihat jelas'.tr,
            'Tahan sebentar, foto diambil otomatis'.tr,
          )
        : auto
        ? ('Arahkan ke struk'.tr, 'Tahan sebentar saat struk terdeteksi'.tr)
        : ('Siapkan struk'.tr, 'Arahkan ke struk, lalu ketuk tombol'.tr);
    return Scaffold(
      backgroundColor: const Color(0xFF1B1511),
      body: Stack(
        fit: StackFit.expand,
        children: [
          DuneImage(DuneArt.stoneTexture, isDay: false),
          // Tekstur batu mengisi layar sampai kamera siap; digelapkan supaya
          // sama redupnya dengan acuan.
          ColoredBox(color: _dark.withValues(alpha: 0.4)),
          Positioned.fill(child: _camera.buildPreview(context)),
          const Positioned.fill(child: _Scrim()),
          _Frame(
            top: 150 + inset,
            bottom: 270 + bottomInset,
            steady: steady,
            accent: Color.lerp(tokens.accent, _amber, 0.6) ?? _amber,
          ),
          Positioned(
            left: 20,
            top: 50 + inset,
            child: _RoundControl(
              icon: DuneIcons.tutup,
              label: 'Tutup pemindai'.tr,
              onTap: _close,
            ),
          ),
          Positioned(
            right: 20,
            top: 50 + inset,
            child: _RoundControl(
              icon: DuneIcons.galeri,
              label: 'Ambil dari galeri'.tr,
              onTap: _gallery,
            ),
          ),
          Positioned(
            left: 76,
            right: 76,
            top: 50 + inset,
            height: 46,
            child: Center(
              child: Semantics(
                header: true,
                child: Text(
                  'Pindai struk'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(
                    context,
                    size: 17,
                    weight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 152 + bottomInset,
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: DuneText.body(
                      context,
                      size: 18,
                      weight: FontWeight.w700,
                      color: _ink,
                      height: 1.5,
                    ),
                  ),
                  Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: DuneText.body(
                      context,
                      size: 14,
                      weight: FontWeight.w400,
                      color: _soft,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 40 + bottomInset,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoundControl(
                  size: 52,
                  fill: _dark,
                  label: 'Lampu kilat'.tr,
                  selected: _camera.torchOn,
                  onTap: _camera.hasTorch
                      ? () {
                          AppHaptics.tick();
                          unawaited(_camera.setTorch(!_camera.torchOn));
                        }
                      : null,
                  child: CustomPaint(
                    size: const Size.square(22),
                    painter: _TorchPainter(
                      on: _camera.torchOn,
                      color: _camera.torchOn ? _amber : _ink,
                    ),
                  ),
                ),
                const SizedBox(width: 44),
                _Shutter(
                  progress: auto ? _camera.steadyProgress : 0,
                  busy: _taking,
                  label: 'Ambil foto'.tr,
                  onTap: () => unawaited(_shoot()),
                ),
                const SizedBox(width: 44),
                _RoundControl(
                  size: 52,
                  fill: _dark,
                  icon: DuneIcons.ubah,
                  label: 'Isi sendiri'.tr,
                  onTap: _close,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bayangan atas dan bawah supaya tulisan terbaca di atas gambar apa pun.
class _Scrim extends StatelessWidget {
  const _Scrim();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _dark.withValues(alpha: 0.62),
            _dark.withValues(alpha: 0.0),
            _dark.withValues(alpha: 0.0),
            _dark.withValues(alpha: 0.7),
          ],
          stops: const [0, 0.22, 0.6, 1],
        ),
      ),
    ),
  );
}

/// Bingkai sudut amber tempat struk diarahkan. Menebal dan terang saat
/// struk terlihat jelas.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.top,
    required this.bottom,
    required this.steady,
    required this.accent,
  });

  final double top;
  final double bottom;
  final bool steady;
  final Color accent;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 62,
    right: 62,
    top: top,
    bottom: bottom,
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: steady ? 1 : 0),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 240),
          builder: (context, t, _) => CustomPaint(
            painter: _FramePainter(color: accent, strength: t),
          ),
        ),
      ),
    ),
  );
}

class _FramePainter extends CustomPainter {
  const _FramePainter({required this.color, required this.strength});

  final Color color;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 32.0;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.72 + 0.28 * strength)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 + strength
      ..strokeCap = StrokeCap.square;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, arm)
      ..lineTo(0, 0)
      ..lineTo(arm, 0)
      ..moveTo(w - arm, 0)
      ..lineTo(w, 0)
      ..lineTo(w, arm)
      ..moveTo(w, h - arm)
      ..lineTo(w, h)
      ..lineTo(w - arm, h)
      ..moveTo(arm, h)
      ..lineTo(0, h)
      ..lineTo(0, h - arm);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.color != color || old.strength != strength;
}

/// Tombol bulat di atas kamera: isi gelap tembus pandang dan garis tepi.
class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.label,
    required this.onTap,
    this.icon,
    this.child,
    this.size = 46,
    this.fill = _scrim,
    this.selected = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? child;
  final double size;
  final Color fill;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: DunePress(
          onTap: onTap,
          // Kamera selalu gelap, jadi kacanya kaca Malam.
          child: Theme(
            data: DuneTheme.night,
            child: DuneThinGlass(
              radius: size / 2,
              base: fill.withValues(alpha: 0.6),
              rim: selected ? _amber.withValues(alpha: 0.8) : null,
              rimWidth: 1,
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child:
                      child ??
                      Icon(
                        icon,
                        size: size >= 50 ? 22 : 22,
                        color: onTap == null
                            ? _soft.withValues(alpha: 0.4)
                            : _ink,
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

/// Rana besar: cincin krem dan cakram di dalamnya. Saat struk terlihat
/// jelas cincin amber terisi mengitari sampai foto diambil.
class _Shutter extends StatelessWidget {
  const _Shutter({
    required this.progress,
    required this.busy,
    required this.label,
    required this.onTap,
  });

  final double progress;
  final bool busy;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: !busy,
    label: label,
    excludeSemantics: true,
    child: Tooltip(
      message: label,
      child: DunePress(
        onTap: busy ? null : onTap,
        child: SizedBox.square(
          dimension: 80,
          child: CustomPaint(
            painter: _ShutterPainter(progress: progress, busy: busy),
          ),
        ),
      ),
    ),
  );
}

class _ShutterPainter extends CustomPainter {
  const _ShutterPainter({required this.progress, required this.busy});

  final double progress;
  final bool busy;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = _ink;
    canvas.drawCircle(c, 38, ring);
    canvas.drawCircle(
      c,
      busy ? 27 : 31,
      Paint()..color = const Color(0xFFEFE5D0),
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 38),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = _amber,
      );
    }
  }

  @override
  bool shouldRepaint(_ShutterPainter old) =>
      old.progress != progress || old.busy != busy;
}

/// Ikon lampu kilat: cakram dengan empat penanda (sesuai acuan). Terisi
/// penuh dan amber saat menyala.
class _TorchPainter extends CustomPainter {
  const _TorchPainter({required this.on, required this.color});

  final bool on;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawCircle(c, 5.2, line);
    if (on) {
      canvas.drawCircle(c, 5.2, Paint()..color = color);
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 5.2),
        math.pi / 2,
        math.pi,
        true,
        Paint()..color = color,
      );
    }
    for (final a in [0.0, math.pi / 2, math.pi, 3 * math.pi / 2]) {
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * 8.4, c + d * 10.6, line);
    }
  }

  @override
  bool shouldRepaint(_TorchPainter old) => old.on != on || old.color != color;
}
