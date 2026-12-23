import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';

/// Tombol saring di judul halaman Dune, dengan lencana jumlah saringan aktif.
class DuneFilterButton extends StatelessWidget {
  const DuneFilterButton({
    super.key,
    required this.activeCount,
    required this.onTap,
  });

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final tooltip = 'Urutkan & saring'.tr;
    return Semantics(
      button: true,
      label: activeCount > 0 ? '$tooltip ($activeCount)' : tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: SizedBox.square(
            dimension: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(DuneIcons.filter, size: 24, color: tokens.text),
                if (activeCount > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.accent,
                      ),
                      child: Text(
                        '$activeCount',
                        style: DuneText.body(
                          context,
                          size: 10,
                          weight: FontWeight.w800,
                          color: const Color(0xFF1A0F08),
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
