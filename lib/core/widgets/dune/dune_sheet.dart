import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';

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
  const DuneSheetSurface({super.key, required this.child});

  final Widget child;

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
          colors: [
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
