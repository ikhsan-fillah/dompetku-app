import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/skin.dart';
import 'dune/dune_switch.dart';

/// Sakelar untuk kedua tema: sakelar kaca [DuneSwitch] di Dune, dan sakelar
/// Paper & Ink (tinta dan kertas) di Tally klasik. Fungsinya sama.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (Skin.of(context).isDune) {
      return DuneSwitch(value: value, onChanged: onChanged);
    }
    return Switch.adaptive(
      value: value,
      activeTrackColor: AppColors.ink,
      activeThumbColor: AppColors.paper,
      inactiveTrackColor: AppColors.line,
      inactiveThumbColor: Colors.white,
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      onChanged: onChanged,
    );
  }
}
