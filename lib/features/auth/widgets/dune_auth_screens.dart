import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_progress.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import 'dune_auth.dart';

/// Kalimat yang muncul kata demi kata (W08 `kata`). Bila animasi sistem
/// mati, seluruh kalimat langsung tampil.
class _WordReveal extends StatefulWidget {
  const _WordReveal({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_WordReveal> createState() => _WordRevealState();
}

class _WordRevealState extends State<_WordReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.text.split(' ');
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Text.rich(
        TextSpan(
          children: [
            for (var i = 0; i < words.length; i++)
              TextSpan(
                text: i == words.length - 1 ? words[i] : '${words[i]} ',
                style: widget.style.copyWith(
                  color: widget.style.color?.withValues(
                    alpha:
                        (widget.style.color?.a ?? 1) *
                        ((_controller.value * (words.length + 2) - i) / 2)
                            .clamp(0.0, 1.0),
                  ),
                ),
              ),
          ],
        ),
        style: widget.style,
      ),
    );
  }
}

/// L02 Mulai: contoh tampilan data, tiga janji, dan tombol mulai.
class DuneStartScreen extends StatelessWidget {
  const DuneStartScreen({
    super.key,
    required this.busy,
    required this.error,
    required this.onStart,
  });

  final bool busy;
  final String? error;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final inset = duneAuthInset(context);
    final rows = [
      ('Gaji September'.tr, '+5.000.000', tokens.earn),
      ('Listrik PLN'.tr, '\u2212438.000', tokens.text),
      ('Warung Sederhana'.tr, '\u221245.000', tokens.text),
      ('Gojek', '\u221232.000', tokens.text),
    ];
    final rowStyle = DuneText.body(
      context,
      size: 14.5,
      weight: FontWeight.w600,
      height: 1.5,
    );
    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DuneAuthBackdrop(
            art: DuneArt.desert,
            dx: -40,
            dy: -160,
            width: 470,
            height: 1019,
            fadeBottom: (0.34, 0.76),
          ),
          Positioned(
            left: 24,
            top: 58 + inset,
            child: const DuneAuthBrand(step: 'Langkah 1 dari 2'),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 112 + inset,
            height: 278,
            child: DuneGlass(
              radius: 26,
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  Positioned(
                    left: 19,
                    top: 15,
                    child: Text(
                      'Contoh tampilan data'.tr,
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w400,
                        color: tokens.textSoft,
                      ),
                    ),
                  ),
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0)
                      Positioned(
                        left: 19,
                        right: 19,
                        top: 51 + i * 41.5 - 10.5,
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: tokens.hairline,
                        ),
                      ),
                    Positioned(
                      left: 19,
                      right: 19,
                      top: 49 + i * 41.5,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(rows[i].$1, style: rowStyle),
                          ),
                          Text(
                            rows[i].$2,
                            style: rowStyle.copyWith(color: rows[i].$3),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Positioned(
                    left: 19,
                    right: 19,
                    top: 214,
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: tokens.panelRim,
                    ),
                  ),
                  Positioned(
                    left: 19,
                    top: 235,
                    child: Text(
                      'Sisa'.tr,
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w400,
                        color: tokens.textSoft,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 19,
                    top: 224,
                    child: Text(
                      'Rp 4.485.000',
                      style: DuneText.title(
                        context,
                        size: 28,
                      ).copyWith(height: 1.05),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 424 + inset,
            child: Text(
              'Mulai kelola uangmu'.tr,
              style: DuneText.title(context, size: 33),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 472 + inset,
            child: _WordReveal(
              text:
                  'Tally mencatat pemasukan dan pengeluaran secara pribadi di perangkat ini. Tidak perlu akun atau koneksi internet.'
                      .tr,
              style: DuneText.body(
                context,
                size: 15,
                weight: FontWeight.w400,
                color: tokens.textSoft,
                height: 1.5,
              ),
            ),
          ),
          for (final (i, item) in [
            (DuneIcons.sidikjari, 'Dibuka dengan sidik jari atau wajah'.tr),
            (DuneIcons.kunci, 'Tanpa akun, tanpa cloud, tanpa iklan'.tr),
            (DuneIcons.kamera, 'Scan struk, lalu kamu yang memutuskan'.tr),
          ].indexed)
            Positioned(
              left: 24,
              right: 24,
              top: 556 + i * 40.0 + inset,
              height: 40,
              child: Row(
                children: [
                  Icon(item.$1, size: 20, color: tokens.accent),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      item.$2,
                      style: DuneText.body(
                        context,
                        size: 14.5,
                        weight: FontWeight.w400,
                        color: tokens.textSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (error != null)
            Positioned(
              left: 24,
              right: 24,
              top: 724 + inset,
              child: Text(
                error!,
                style: DuneText.body(
                  context,
                  size: 13,
                  weight: FontWeight.w600,
                  color: tokens.danger,
                ),
              ),
            ),
          Positioned(
            left: 20,
            right: 20,
            top: 756 + inset,
            child: DuneButton(
              label: busy
                  ? 'Menyiapkan...'.tr
                  : 'Mulai dan pasang kunci biometrik'.tr,
              onPressed: busy ? null : onStart,
            ),
          ),
        ],
      ),
    );
  }
}

/// L03 Pasang kunci biometrik: bulan besar dengan sidik jari di tengahnya.
class DuneBiometricSetupScreen extends StatelessWidget {
  const DuneBiometricSetupScreen({
    super.key,
    required this.busy,
    required this.failed,
    required this.onVerify,
    required this.onUsePin,
  });

  final bool busy;
  final bool failed;
  final VoidCallback onVerify;
  final VoidCallback onUsePin;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final inset = duneAuthInset(context);
    final inkOnMoon = Color.lerp(tokens.accent, Colors.black, 0.62)!;
    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DuneAuthBackdrop(
            art: DuneArt.moonrise,
            dx: 0,
            dy: -96,
            width: 390,
            height: 845,
            fadeBottom: (0.5, 0.78),
          ),
          Positioned(
            left: 24,
            top: 58 + inset,
            child: const DuneAuthBrand(step: 'Langkah 2 dari 2'),
          ),
          Positioned(
            left: 125,
            top: 265 + inset,
            width: 140,
            height: 140,
            child: Semantics(
              button: true,
              label: 'Verifikasi biometrik'.tr,
              excludeSemantics: true,
              child: DunePress(
                enabled: !busy,
                pressedScale: 0.94,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: busy
                      ? null
                      : () {
                          AppHaptics.tick();
                          onVerify();
                        },
                  child: Center(
                    child: Container(
                      width: 112,
                      height: 112,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: (failed ? tokens.danger : inkOnMoon)
                              .withValues(alpha: 0.55),
                        ),
                      ),
                      child: busy
                          ? DuneProgressRing(color: inkOnMoon, size: 40)
                          : Icon(
                              DuneIcons.sidikjari,
                              size: 52,
                              color: failed ? tokens.danger : inkOnMoon,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 550 + inset,
            child: Text(
              'Pasang kunci dulu'.tr,
              style: DuneText.title(context, size: 33),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 609 + inset,
            child: Text(
              'Verifikasi biometrik sekali. Angka tidak akan tampil sebelum kamu lolos. Tally tidak menyimpan data sidik jari atau wajah, itu urusan sistem operasi.'
                  .tr,
              style: DuneText.body(
                context,
                size: 15,
                weight: FontWeight.w400,
                color: tokens.textSoft,
                height: 1.5,
              ),
            ),
          ),
          if (failed)
            Positioned(
              left: 24,
              right: 24,
              top: 679 + inset,
              child: Text(
                'Verifikasi gagal. Silakan coba lagi.'.tr,
                style: DuneText.body(
                  context,
                  size: 13,
                  weight: FontWeight.w600,
                  color: tokens.danger,
                  height: 1.2,
                ),
              ),
            ),
          Positioned(
            left: 24,
            right: 24,
            top: 700 + inset,
            child: DuneButton(
              icon: DuneIcons.sidikjari,
              label: busy ? 'Memverifikasi...'.tr : 'Verifikasi biometrik'.tr,
              onPressed: busy ? null : onVerify,
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 760 + inset,
            height: 48,
            child: Center(
              child: TextButton(
                onPressed: busy ? null : onUsePin,
                child: Text(
                  'Perangkat tanpa biometrik? Pakai PIN'.tr,
                  style: DuneText.body(
                    context,
                    size: 14.5,
                    weight: FontWeight.w600,
                    color: duneAuthLink(tokens),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// L05 Gerbang terkunci: bulan besar, tombol sidik jari kaca 104 px di y 626
/// (letak ini permintaan Ikhsan, jangan dinaikkan), dan tautan Pakai PIN.
class DuneLockScreen extends StatelessWidget {
  const DuneLockScreen({
    super.key,
    required this.busy,
    required this.failed,
    required this.failures,
    required this.hasPin,
    required this.onUnlock,
    required this.onUsePin,
  });

  final bool busy;
  final bool failed;
  final int failures;
  final bool hasPin;
  final VoidCallback onUnlock;
  final VoidCallback onUsePin;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final inset = duneAuthInset(context);
    final glyph = failed ? tokens.danger : tokens.accent;
    // Setelah tiga kali gagal, jalan PIN dibuat menonjol.
    final pinStrong = failures >= 3;
    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DuneAuthBackdrop(
            art: DuneArt.moonrise,
            dx: 0,
            dy: -60,
            width: 390,
            height: 845,
            fadeBottom: (0.58, 0.84),
          ),
          Positioned(
            left: 28,
            right: 28,
            top: 538 + inset,
            child: Text(
              'Sentuh untuk masuk'.tr,
              textAlign: TextAlign.center,
              style: DuneText.title(context, size: 26),
            ),
          ),
          Positioned(
            left: 28,
            right: 28,
            top: 580 + inset,
            child: Text(
              'Catatanmu hanya tersimpan di ponsel ini'.tr,
              textAlign: TextAlign.center,
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w400,
                color: tokens.textSoft,
              ),
            ),
          ),
          Positioned(
            left: 143 - 9,
            top: 626 + inset - 9,
            width: 122,
            height: 122,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: glyph.withValues(alpha: 0.4)),
              ),
              child: Center(
                child: Semantics(
                  button: true,
                  label: 'Verifikasi sidik jari'.tr,
                  excludeSemantics: true,
                  child: DunePress(
                    enabled: !busy,
                    pressedScale: 0.94,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: busy
                          ? null
                          : () {
                              AppHaptics.tick();
                              onUnlock();
                            },
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            key: const Key('dune-lock-button'),
                            width: 104,
                            height: 104,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: tokens.isDay
                                    ? [tokens.glassTop, tokens.glassBottom]
                                    : const [
                                        Color(0x5C1A1216),
                                        Color(0x8F1A1216),
                                      ],
                              ),
                              border: Border.all(color: tokens.glassRim),
                            ),
                            child: busy
                                ? DuneProgressRing(color: glyph, size: 40)
                                : Icon(
                                    DuneIcons.sidikjari,
                                    size: 48,
                                    color: glyph,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (hasPin)
            Positioned(
              left: 95,
              right: 95,
              top: 762 + inset,
              height: 48,
              child: Center(
                child: TextButton.icon(
                  onPressed: onUsePin,
                  icon: Icon(
                    DuneIcons.kunci,
                    size: 20,
                    color: pinStrong ? duneAuthLink(tokens) : tokens.text,
                  ),
                  label: Text(
                    'Pakai PIN'.tr,
                    style: DuneText.body(
                      context,
                      size: 15,
                      weight: FontWeight.w600,
                      color: pinStrong ? duneAuthLink(tokens) : tokens.text,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Terkunci sementara setelah terlalu banyak percobaan: hitung mundur besar
/// di atas bulan.
class DuneLockedOutScreen extends StatelessWidget {
  const DuneLockedOutScreen({super.key, required this.remaining});

  final String remaining;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final inset = duneAuthInset(context);
    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DuneAuthBackdrop(
            art: DuneArt.moonrise,
            dx: 0,
            dy: -60,
            width: 390,
            height: 845,
            dim: 0.45,
          ),
          Positioned(
            left: 28,
            right: 28,
            top: 330 + inset,
            child: Column(
              children: [
                Icon(DuneIcons.kunci, size: 40, color: tokens.accent),
                const SizedBox(height: 20),
                Text(
                  'Jeda sebentar.'.tr,
                  textAlign: TextAlign.center,
                  style: DuneText.title(context, size: 33),
                ),
                const SizedBox(height: 12),
                Text(
                  'Terlalu banyak percobaan biometrik. Demi keamanan, coba lagi setelah hitung mundur selesai.'
                      .tr,
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 14,
                    weight: FontWeight.w400,
                    color: tokens.textSoft,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  remaining,
                  style: DuneText.amount(context, size: 56),
                ),
                const SizedBox(height: 14),
                Text(
                  'Data keuanganmu tetap tersembunyi'.tr,
                  style: DuneText.body(
                    context,
                    size: 13,
                    weight: FontWeight.w400,
                    color: tokens.textMuted,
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
