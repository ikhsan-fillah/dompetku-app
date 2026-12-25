import 'package:flutter/material.dart';

import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_press.dart';

/// Kotak isian bergaya kaca tipis (prototipe L17): ikon di kiri, label kecil,
/// lalu isi. Mengetuk kotak memanggil [onTap] bila ada (mis. membuka pilihan).
class DuneBudgetField extends StatelessWidget {
  const DuneBudgetField({
    super.key,
    required this.icon,
    required this.label,
    required this.child,
    this.iconColor,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color? iconColor;
  final String label;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Isi kotak: mengikuti warna Dune, isi #FFE2BA@0.1 di Malam.
  static Color fill(DuneTokens tokens) => tokens.isDay
      ? const Color(0x73FFFFFF)
      : const Color(0x1AFFE2BA);

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final box = Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: fill(tokens),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.text.withValues(alpha: 0.13)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor ?? tokens.textSoft),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(
                    context,
                    size: 12,
                    weight: FontWeight.w400,
                    color: tokens.textMuted,
                    height: 1.2,
                  ),
                ),
                child,
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
    if (onTap == null) return box;
    return Semantics(
      button: true,
      label: label,
      child: DunePress(
        onTap: () {
          AppHaptics.tick();
          onTap!();
        },
        child: box,
      ),
    );
  }
}

/// Kotak tanggal Mulai/Selesai: label kecil di atas, tanggal di bawahnya.
class DuneBudgetDateBox extends StatelessWidget {
  const DuneBudgetDateBox({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final String value;
  final String? semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: semanticLabel ?? '$label, $value',
      excludeSemantics: true,
      child: DunePress(
        onTap: () {
          AppHaptics.tick();
          onTap();
        },
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: DuneBudgetField.fill(tokens),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tokens.text.withValues(alpha: 0.13)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: DuneText.body(
                  context,
                  size: 12.5,
                  weight: FontWeight.w400,
                  color: tokens.textMuted,
                  height: 1.3,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: DuneText.body(
                    context,
                    size: 15.5,
                    weight: FontWeight.w600,
                    color: tokens.text,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Judul bagian kecil ("Periode") berwarna krem, 13,5/700.
class DuneBudgetSection extends StatelessWidget {
  const DuneBudgetSection(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: 21,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                style: DuneText.body(
                  context,
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: tokens.isDay
                      ? const Color(0xFF432E1E)
                      : const Color(0xFFD9C2A2),
                  height: 1.5,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Tautan teks kecil beraksen ("Bulan ini").
class DuneBudgetLink extends StatelessWidget {
  const DuneBudgetLink({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: () {
            AppHaptics.tick();
            onTap();
          },
          radius: 28,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Text(
              label,
              style: DuneText.body(
                context,
                size: 12.5,
                weight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? tokens.text : tokens.accent,
                height: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Panah kembali di kiri atas layar penuh.
class DuneBackButton extends StatelessWidget {
  const DuneBackButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          child: SizedBox.square(
            dimension: 48,
            child: Icon(DuneIcons.kembali, size: 22, color: tokens.text),
          ),
        ),
      ),
    );
  }
}
