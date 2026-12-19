import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/lift_segmented.dart';

/// Pemilih dua atau tiga bagian selebar layar. Bagian terpilih berlatar tinta,
/// sama dengan chip aktif di bagian lain app.
class StockSegmented<T> extends StatelessWidget {
  const StockSegmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;

  /// Pasangan nilai dan teks, dalam urutan tampil.
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return LiftSegmented<T>(
      segments: [
        for (final (option, label) in options)
          LiftSegment(value: option, label: label, color: AppColors.ink),
      ],
      selected: value,
      onChanged: onChanged,
      minHeight: 40,
      verticalPadding: 0,
      labelSize: 13,
      activeLabelColor: AppColors.paper,
      inactiveLabelColor: AppColors.ink2,
      containerRadius: AppRadius.button + 2,
      containerBorderColor: AppColors.line,
      thumbRadius: AppRadius.button - 1,
    );
  }
}
