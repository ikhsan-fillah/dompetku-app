import 'package:flutter/material.dart';

import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';

/// Ikon di lingkaran lembut berwarna, misalnya ikon kategori.
class DuneIconDisc extends StatelessWidget {
  const DuneIconDisc({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.15),
    ),
    child: Icon(icon, size: size * 0.48, color: color),
  );
}

/// Baris daftar tenang: ikon, judul, keterangan, lalu nilai di kanan. Garis
/// pemisahnya ada di atas, jadi baris pertama memakai [first].
class DuneRow extends StatelessWidget {
  const DuneRow({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.first = false,
    this.titleColor,
    this.padding = const EdgeInsets.symmetric(vertical: 12),
  });

  /// Baris pengaturan: ikon emas dan panah ke halamannya.
  factory DuneRow.link({
    Key? key,
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    bool first = false,
  }) => DuneRow(
    key: key,
    title: title,
    subtitle: subtitle,
    onTap: onTap,
    first: first,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
    leading: Builder(
      builder: (context) =>
          Icon(icon, size: 23, color: DuneTokens.of(context).accent),
    ),
    trailing: Builder(
      builder: (context) => Icon(
        DuneIcons.kanan,
        size: 18,
        color: DuneTokens.of(context).textMuted,
      ),
    ),
  );

  final String title;
  final Widget? leading;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool first;

  /// Untuk tindakan berbahaya; null memakai warna teks biasa.
  final Color? titleColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final row = DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: tokens.hairline)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: padding,
          child: LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 13)],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DuneText.body(
                          context,
                          weight: FontWeight.w600,
                          height: 1.3,
                          color: titleColor,
                        ),
                      ),
                      if (subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              size: 12.5,
                              height: 1.35,
                              color: tokens.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  // Judul selalu kebagian tempat, juga saat teks diperbesar.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
                    child: trailing,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: onTap, child: row),
        ),
      ),
    );
  }
}

/// Nominal di ujung baris. Biru dan bertanda tambah hanya untuk uang masuk.
class DuneRowAmount extends StatelessWidget {
  const DuneRowAmount(this.text, {super.key, this.isIncome = false});

  final String text;
  final bool isIncome;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      isIncome ? '+$text' : text,
      maxLines: 1,
      style: DuneText.amount(
        context,
        size: 15,
        color: isIncome ? DuneTokens.of(context).earn : null,
      ).copyWith(letterSpacing: 0),
    ),
  );
}

/// Judul bagian, dengan tautan opsional di kanan.
class DuneSectionTitle extends StatelessWidget {
  const DuneSectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: DuneText.title(context, size: 16)),
          ),
        ),
        if (action != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
            child: TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: DuneTokens.of(context).accent,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w600,
                ),
              ),
              child: Text(action!),
            ),
          ),
      ],
    ),
  );
}

/// Batang anggaran: amber, terang saat hampir habis, karat saat lewat batas.
class DuneMeter extends StatelessWidget {
  const DuneMeter({
    super.key,
    required this.value,
    this.height = 12,
    this.color,
  });

  /// Porsi terpakai; di atas 1 berarti lewat batas.
  final double value;
  final double height;

  /// Mengganti warna otomatis, misalnya biru untuk tabungan.
  final Color? color;

  static const warnAt = 0.9;

  static Color colorFor(DuneTokens tokens, double value) {
    if (value > 1) return tokens.danger;
    if (value >= warnAt) return tokens.accent;
    return tokens.isDay ? const Color(0xFF8E6B4C) : const Color(0xFFC9A77E);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final fill = color ?? colorFor(tokens, value);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: ColoredBox(
        color: tokens.text.withValues(alpha: 0.1),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: t,
              child: child,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height / 2),
                gradient: LinearGradient(
                  colors: [
                    Color.lerp(
                      fill,
                      tokens.isDay
                          ? const Color(0xFF2B1D14)
                          : const Color(0xFF1A0D06),
                      0.34,
                    )!,
                    fill,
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

/// Keadaan kosong atau gagal di halaman Dune.
class DuneMessage extends StatelessWidget {
  const DuneMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DuneIconDisc(icon: icon, color: tokens.accent, size: 72),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: DuneText.title(context, size: 20),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: DuneText.body(context, size: 14, color: tokens.textMuted),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}
