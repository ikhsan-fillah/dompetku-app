import 'package:flutter/material.dart';

import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Tombol "tahan untuk menghapus" (W21 `tahan`): isian merah mengisi dari kiri
/// selama [holdDuration]. Dilepas sebelum penuh, isian mundur dan tidak terjadi
/// apa-apa; penuh memanggil [onConfirmed] satu kali.
///
/// Bila animasi sistem dimatikan isian maju bertahap (lima langkah) dan tombol
/// tidak bergetar saat ditekan. Pembaca layar mendapat aksi ketuk biasa lewat
/// [onAccessibleConfirm] (di Profil membuka dialog ketik HAPUS).
class DuneHoldButton extends StatefulWidget {
  const DuneHoldButton({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.onAccessibleConfirm,
    this.holdDuration = const Duration(milliseconds: 1250),
    this.busy = false,
  });

  final String label;
  final VoidCallback onConfirmed;

  /// Jalan lain bagi TalkBack dan papan tombol. Kosong: memakai [onConfirmed].
  final VoidCallback? onAccessibleConfirm;
  final Duration holdDuration;
  final bool busy;

  @override
  State<DuneHoldButton> createState() => _DuneHoldButtonState();
}

class _DuneHoldButtonState extends State<DuneHoldButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: widget.holdDuration,
    reverseDuration: const Duration(milliseconds: 320),
  )..addStatusListener(_onStatus);

  bool _fired = false;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_fired) {
      _fired = true;
      AppHaptics.press();
      widget.onConfirmed();
    }
  }

  void _down() {
    if (widget.busy) return;
    _fired = false;
    if (!MediaQuery.disableAnimationsOf(context)) AppHaptics.lift();
    _fill.forward();
  }

  void _up() {
    if (_fill.status == AnimationStatus.completed) return;
    _fill.reverse();
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    const red = Color(0xFFB8482A);
    final ink = tokens.isDay
        ? const Color(0xFF7A2A14)
        : const Color(0xFFF2A98C);
    return Semantics(
      button: true,
      enabled: !widget.busy,
      label: widget.label,
      onTap: widget.busy
          ? null
          : (widget.onAccessibleConfirm ?? widget.onConfirmed),
      child: ExcludeSemantics(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _down(),
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: AnimatedBuilder(
            animation: _fill,
            builder: (context, _) {
              final raw = _fill.value;
              final value = reduce ? (raw * 5).floor() / 5 : raw;
              return ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: DecoratedBox(
                  key: const ValueKey('dune-hold-button'),
                  decoration: ShapeDecoration(
                    shape: StadiumBorder(
                      side: BorderSide(color: red.withValues(alpha: 0.7)),
                    ),
                    color: red.withValues(alpha: 0.14),
                  ),
                  child: SizedBox(
                    height: 56,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: value,
                            child: const ColoredBox(
                              key: ValueKey('dune-hold-fill'),
                              color: red,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              size: 16,
                              weight: FontWeight.w700,
                              color: value > 0.5
                                  ? const Color(0xFFFFF1E8)
                                  : ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
