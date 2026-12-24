import 'package:flutter/material.dart';

import '../../theme/dune/dune_tokens.dart';
import 'dune_press.dart';

/// Tombol bulat kaca bergaris tepi (kalender di Transaksi, tutup di lembar).
/// Ukuran bawaan 46; area ketuk minimal 46.
class DuneRoundButton extends StatelessWidget {
  const DuneRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 46,
    this.iconSize = 22,
  });

  final IconData icon;

  /// Dibacakan pembaca layar.
  final String label;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      enabled: onTap != null,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: DunePress(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tokens.isDay ? null : tokens.glassBase,
              border: Border.all(color: tokens.controlRim),
              gradient: tokens.isDay
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [tokens.glassFill.first, tokens.panelBottom],
                    )
                  : null,
              boxShadow: tokens.isDay
                  ? [
                      BoxShadow(
                        color: tokens.shadow.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                        spreadRadius: -4,
                      ),
                    ]
                  : null,
            ),
            child: Icon(icon, size: iconSize, color: tokens.text),
          ),
        ),
      ),
    );
  }
}
