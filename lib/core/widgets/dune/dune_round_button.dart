import 'package:flutter/material.dart';

import '../../theme/dune/dune_tokens.dart';
import 'dune_press.dart';
import 'dune_surface.dart';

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
    this.iconColor,
  });

  final IconData icon;

  /// Dibacakan pembaca layar.
  final String label;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color? iconColor;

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
          child: DuneThinGlass(
            radius: size / 2,
            onImage: true,
            child: SizedBox.square(
              dimension: size,
              child: Icon(
                icon,
                size: iconSize,
                color: iconColor ?? tokens.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
