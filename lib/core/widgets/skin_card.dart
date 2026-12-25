import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/skin.dart';
import 'app_card.dart';
import 'dune/dune_surface.dart';

/// Kartu satu blok yang mengikuti tema: kaca [DunePanel] di Dune, [AppCard]
/// di Tally klasik. Dipakai halaman yang isinya sama di kedua tema.
class SkinCard extends StatelessWidget {
  const SkinCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.card),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (Skin.of(context).isDune) {
      return DunePanel(padding: padding, child: child);
    }
    return AppCard(margin: EdgeInsets.zero, padding: padding, child: child);
  }
}
