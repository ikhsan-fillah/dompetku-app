import 'package:flutter/material.dart';

import '../../theme/dune/dune_theme.dart';
import '../../utils/haptics.dart';
import 'dune_press.dart';
import '../../theme/dune/dune_tokens.dart';

/// [primary] rempah untuk aksi utama, [water] untuk tabungan dan cadangan,
/// [ghost] untuk aksi kedua, [danger] untuk yang tidak bisa diurungkan.
enum DuneButtonKind { primary, water, ghost, danger }

/// Tombol kapsul tema Dune. Letakkan di induk yang lebarnya terbatas.
class DuneButton extends StatelessWidget {
  const DuneButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = DuneButtonKind.primary,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final DuneButtonKind kind;
  final bool loading;

  static const _shape = StadiumBorder();

  static (List<Color>, Color) _look(DuneButtonKind kind, DuneTokens tokens) =>
      switch (kind) {
        DuneButtonKind.primary => (
          const [Color(0xFFFFC482), Color(0xFFE8862F)],
          const Color(0xFF1A0F08),
        ),
        DuneButtonKind.water => (
          const [Color(0xFFB5E2FB), Color(0xFF6FBDEB)],
          const Color(0xFF06202F),
        ),
        DuneButtonKind.ghost => (
          [tokens.glassTop, tokens.panelBottom],
          tokens.text,
        ),
        DuneButtonKind.danger => (
          const [Color(0xFFB8482A), Color(0xFF9C3A20)],
          const Color(0xFFFFF1E8),
        ),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final enabled = onPressed != null && !loading;
    final (colors, ink) = _look(kind, tokens);
    return Semantics(
      button: true,
      enabled: enabled,
      child: DunePress(
        enabled: enabled,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: kind == DuneButtonKind.ghost
                ? StadiumBorder(side: BorderSide(color: tokens.controlRim))
                : _shape,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: enabled
                  ? colors
                  : [
                      for (final color in colors)
                        color.withValues(alpha: color.a * 0.45),
                    ],
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: _shape,
              onTap: enabled
                  ? () {
                      AppHaptics.tick();
                      onPressed!();
                    }
                  : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (loading) ...[
                        SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ink,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ] else if (icon != null) ...[
                        Icon(icon, size: 20, color: ink),
                        const SizedBox(width: 10),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: DuneText.body(
                            context,
                            size: 16,
                            weight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol ikon bulat 48 px untuk kepala halaman dan aksi di daftar.
class DuneIconButton extends StatelessWidget {
  const DuneIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = 0,
  });

  final IconData icon;

  /// Dibacakan pembaca layar dan muncul saat ditahan.
  final String label;
  final VoidCallback? onPressed;

  /// Angka kecil di sudut, misalnya jumlah draf. Nol berarti tidak tampil.
  final int badge;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Badge.count(
      count: badge,
      isLabelVisible: badge > 0,
      backgroundColor: tokens.accent,
      textColor: tokens.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: tokens.panelRim),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.glassTop, tokens.panelBottom],
          ),
        ),
        child: IconButton(
          tooltip: label,
          onPressed: onPressed,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          icon: Icon(
            icon,
            size: 20,
            color: tokens.text.withValues(alpha: onPressed == null ? 0.4 : 1),
          ),
        ),
      ),
    );
  }
}

/// Chip pilihan: filter daftar, kategori, periode.
class DuneChip extends StatelessWidget {
  const DuneChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final ink = selected ? tokens.background : tokens.textSoft;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Area ketuk 48 px, tetapi chip yang terlihat hanya sekitar 36 px.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: selected ? tokens.text : tokens.panelTop,
                shape: StadiumBorder(
                  side: selected
                      ? BorderSide.none
                      : BorderSide(color: tokens.panelRim),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16, color: ink),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      maxLines: 1,
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
