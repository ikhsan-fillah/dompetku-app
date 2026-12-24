import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/dune/dune_assets.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import 'dune_page.dart';
import 'dune_scene.dart';

/// Lembar bawah bergaya Dune. Temanya ikut halaman pemanggil.
Future<T?> showDuneSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0xA6100A06),
  builder: (context) => _SheetFrame(title: title, child: builder(context)),
);

/// Lembar bawah yang mengikuti tema pemanggil: kaca Dune bila dipanggil dari
/// halaman Dune, lembar biasa di tampilan klasik. Ruang keyboard diatur di
/// sini, jadi [child] tidak perlu mengurusnya. Dipakai lembar yang dipakai
/// kedua tema.
Future<T?> showSkinSheet<T>(
  BuildContext context,
  WidgetBuilder child, {
  bool dragHandle = false,
}) {
  final dune = DuneTokens.maybeOf(context) != null ? Theme.of(context) : null;
  Widget padded(BuildContext sheetContext) => Padding(
    padding: EdgeInsets.only(
      bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
    ),
    child: child(sheetContext),
  );
  if (dune == null) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: dragHandle,
      backgroundColor: AppColors.card,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        side: BorderSide(color: AppColors.line),
      ),
      builder: padded,
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xA6100A06),
    builder: (sheetContext) => Theme(
      data: dune,
      child: DuneSheetSurface(child: padded(sheetContext)),
    ),
  );
}

/// Membuka [builder] sebagai lembar yang berdiri seperti satu layar (Catat):
/// gurun buram memenuhi layar, mengetuknya menutup, dan lembar naik dari
/// bawah dengan pegas lentur. [dune] adalah tema Dune pemanggil.
Future<T?> showDuneScreenSheet<T>(
  BuildContext context, {
  required ThemeData dune,
  required WidgetBuilder builder,
  T? dismissResult,
  DuneScene? scene,
}) {
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showGeneralDialog<T>(
    context: context,
    barrierLabel: 'Tutup',
    barrierColor: Colors.transparent,
    transitionDuration: reduce
        ? Duration.zero
        : const Duration(milliseconds: 360),
    pageBuilder: (sheetContext, animation, _) => Theme(
      data: dune,
      child: Material(
        type: MaterialType.transparency,
        child: _DuneScreenSheet(
          animation: animation,
          onDismiss: () => Navigator.of(sheetContext).pop(dismissResult),
          scene: scene ?? _DuneScreenSheet.defaultScene,
          child: builder(sheetContext),
        ),
      ),
    ),
  );
}

class _DuneScreenSheet extends StatelessWidget {
  const _DuneScreenSheet({
    required this.animation,
    required this.onDismiss,
    required this.scene,
    required this.child,
  });

  final DuneScene scene;
  final Animation<double> animation;
  final VoidCallback onDismiss;
  final Widget child;

  /// Gurun buram 520 lebar di x -60, y -300 (prototipe L09).
  static const defaultScene = DuneScene(
    art: DuneArt.desertBlur,
    dx: -60,
    dy: -300,
    stops: [0.0, 0.5],
    alphas: [0.45, 0.7],
  );

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: curved,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDismiss,
            child: DuneBackdrop(scene: scene),
          ),
        ),
        SlideTransition(
          position: curved.drive(
            Tween(begin: const Offset(0, 1), end: Offset.zero),
          ),
          child: Align(alignment: Alignment.bottomCenter, child: child),
        ),
      ],
    );
  }
}

/// Konteks dengan tema klasik, untuk membuka lembar lama yang belum punya
/// versi Dune. Tanpa ini teks gelapnya bercampur dengan warna Dune.
BuildContext classicContext(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).context;

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Padding(
      // Naik bersama keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: tokens.panelRim)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(tokens.glassTop, tokens.background),
              tokens.background,
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: tokens.text.withValues(alpha: 0.25),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Semantics(
                  header: true,
                  child: Text(title, style: DuneText.title(context, size: 22)),
                ),
                const SizedBox(height: 12),
                Flexible(child: SingleChildScrollView(child: child)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kulit lembar bawah Dune untuk lembar yang mengatur isinya sendiri (judul,
/// keyboard, gulir), seperti lembar Catat: latar kaca, garis tepi, dan
/// pegangan. Pemanggil yang mengurus ruang untuk keyboard.
class DuneSheetSurface extends StatelessWidget {
  const DuneSheetSurface({
    super.key,
    required this.child,
    this.translucent = false,
    this.warm = false,
  });

  final Widget child;

  /// Lembar buram berwarna pasir senja (Urutkan, Periode, Tanggal): Malam
  /// bergradasi cokelat tua, Siang rata mengikuti warna dasar.
  final bool warm;

  /// Lembar tembus pandang di atas latar gambar (Catat); bawaannya buram
  /// berlatar warna dasar.
  final bool translucent;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(top: BorderSide(color: tokens.panelRim)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: warm
              ? (tokens.isDay
                    ? [tokens.background, tokens.background]
                    : [
                        Color.lerp(tokens.background, tokens.accent, 0.09)!,
                        Color.lerp(tokens.background, tokens.accent, 0.02)!,
                      ])
              : translucent
              ? (tokens.isDay
                    ? [tokens.panelTop, tokens.panelBottom]
                    : [
                        Color.alphaBlend(tokens.glassTop, tokens.glassBase),
                        tokens.glassBase,
                      ])
              : [
                  Color.alphaBlend(tokens.glassTop, tokens.background),
                  tokens.background,
                ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: tokens.text.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(height: 6),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}
