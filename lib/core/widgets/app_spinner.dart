import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/dune/dune_tokens.dart';
import 'dune/dune_progress.dart';

/// Penanda memuat: cincin Dune di tema Dune, lingkaran bawaan di Tally klasik.
class AppSpinner extends StatelessWidget {
  const AppSpinner({super.key, this.color, this.size = 28, this.strokeWidth});

  /// Null memakai warna bawaan temanya.
  final Color? color;

  /// Ukuran cincin Dune; lingkaran klasik mengikuti kotak induknya.
  final double size;

  /// Tebal garis lingkaran klasik.
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.maybeOf(context);
    if (tokens == null) {
      return CircularProgressIndicator(color: color, strokeWidth: strokeWidth);
    }
    return Semantics(
      label: 'Memuat'.tr,
      child: DuneProgressRing(
        color: color ?? tokens.accent,
        size: size,
        stroke: size < 24 ? 2 : 3,
      ),
    );
  }
}
