import 'package:flutter/material.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_press.dart';
import 'dune_surface.dart';

/// Chip pilihan Dune yang garis tepinya menggambar diri (W04 `chip`): chip
/// terpilih berisi krem; chip lain berupa kapsul kaca yang garisnya digambar
/// dari kiri bawah mengelilingi kapsul saat ia dilepas. Pegas halus, bisa
/// dipotong di tengah gerak. Tanpa animasi sistem langsung berganti.
class DuneDrawChip extends StatelessWidget {
  const DuneDrawChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 36,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: DunePress(
          onTap: onTap == null
              ? null
              : () {
                  if (!selected) AppHaptics.sel();
                  onTap!();
                },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: DuneSpringBuilder(
              target: selected ? 1 : 0,
              builder: (context, t, _) {
                final fill = t.clamp(0.0, 1.0);
                return DuneThinGlass(
                  radius: 999,
                  // Garis penuh saat tidak terpilih, hilang saat terpilih.
                  edgeProgress: (1 - t).clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: const StadiumBorder(),
                      color: tokens.text.withValues(alpha: fill),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 7,
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[
                              Icon(
                                icon,
                                size: 16,
                                color: Color.lerp(
                                  tokens.textSoft,
                                  tokens.background,
                                  fill,
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              label,
                              maxLines: 1,
                              style: DuneText.body(
                                context,
                                size: 13,
                                weight: FontWeight.w600,
                                color: Color.lerp(
                                  tokens.isDay
                                      ? tokens.textSoft
                                      : const Color(0xFFD8B58A),
                                  tokens.background,
                                  fill,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
