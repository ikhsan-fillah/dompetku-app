import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/budget_status.dart';
import '../utils/haptics.dart';

/// Level baru bila [next] lebih berat dari [previous]; selain itu null.
BudgetLevel? levelCrossedUp(BudgetLevel previous, BudgetLevel next) =>
    next.index > previous.index ? next : null;

/// Menggetarkan [child] sekali (geser mendatar 450 ms) dan memberi haptik
/// ketika [level] naik ke level yang lebih berat selagi widget tampil.
/// Tidak bereaksi saat pertama kali dibangun, jadi membuka halaman tidak
/// menggetarkan apa pun.
class LevelShake extends StatefulWidget {
  const LevelShake({super.key, required this.level, required this.child});

  final BudgetLevel level;
  final Widget child;

  static const Duration duration = Duration(milliseconds: 450);

  @override
  State<LevelShake> createState() => _LevelShakeState();
}

class _LevelShakeState extends State<LevelShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: LevelShake.duration,
  );

  @override
  void didUpdateWidget(covariant LevelShake old) {
    super.didUpdateWidget(old);
    final crossed = levelCrossedUp(old.level, widget.level);
    if (crossed == null) return;
    if (crossed == BudgetLevel.exceeded) {
      AppHaptics.error();
    } else {
      AppHaptics.warn();
    }
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduce) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        final dx = t == 0 || t == 1
            ? 0.0
            : math.sin(t * math.pi * 6) * 6 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Guncang tiga kali kecil bila isian keliru (W04 `guncang`). Berbeda dari
/// [LevelShake] yang menunggu anggaran melewati ambang, ini bergerak tiap
/// kali [trigger] naik. Getar ringan; dengan "kurangi gerak" tidak bergerak
/// (hanya pesan yang tampil). Dipakai kedua tema.
class ErrorShake extends StatefulWidget {
  const ErrorShake({super.key, required this.trigger, required this.child});

  /// Naikkan angka ini untuk mengguncang.
  final int trigger;
  final Widget child;

  @override
  State<ErrorShake> createState() => _ErrorShakeState();
}

class _ErrorShakeState extends State<ErrorShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(covariant ErrorShake old) {
    super.didUpdateWidget(old);
    if (widget.trigger == old.trigger) return;
    AppHaptics.lift();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduce) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final t = _c.value;
      // Tiga ayunan penuh yang meredam.
      final dx = t == 0 || t == 1
          ? 0.0
          : math.sin(t * math.pi * 6) * 7 * (1 - t) * (1 - t * 0.2);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
  );
}
