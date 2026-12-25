import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/dune/dune_theme.dart';
import '../theme/dune/dune_tokens.dart';
import 'app_button.dart';
import 'dune/dune_button.dart';
import 'dune/dune_confirm.dart';
import 'dune/dune_surface.dart';

/// Dialog standar aplikasi: kartu bergaris, judul display, dan dua tombol
/// [AppButton] sejajar (batal di kiri, aksi di kanan). Semua dialog konfirmasi
/// dan isian memakai ini supaya tombolnya seragam.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    required this.confirmLabel,
    required this.onConfirm,
    required this.onCancel,
    this.cancelLabel,
    this.confirmKind = AppButtonKind.primary,
  });

  final String title;

  /// Teks penjelasan di bawah judul. Bisa dikombinasikan dengan [content].
  final String? message;

  /// Isi tambahan, mis. kolom isian.
  final Widget? content;
  final String confirmLabel;

  /// Null membuat tombol aksi nonaktif (mis. menunggu isian valid).
  final VoidCallback? onConfirm;
  final VoidCallback onCancel;
  final String? cancelLabel;
  final AppButtonKind confirmKind;

  @override
  Widget build(BuildContext context) {
    // Tidak null bila dialog dibuka dari halaman Dune.
    final dune = DuneTokens.maybeOf(context);
    return AlertDialog(
      backgroundColor: dune == null ? AppColors.card : duneOpaqueTop(dune),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dune == null ? AppRadius.hero : 26),
        side: BorderSide(
          color: dune == null ? AppColors.line : duneEdgeColor(dune),
        ),
      ),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
      actionsPadding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
      title: Text(
        title,
        style: dune == null
            ? AppText.display(size: 20)
            : DuneText.title(context, size: 20),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message != null)
              Text(
                message!,
                style: dune == null
                    ? AppText.body(
                        size: 13,
                        color: AppColors.ink2,
                        height: 1.45,
                      )
                    : DuneText.body(context, size: 14, color: dune.textSoft),
              ),
            if (message != null && content != null) const SizedBox(height: 16),
            // Jarak judul ke isian sama dengan jarak isian ke tombol (18).
            if (message == null && content != null) const SizedBox(height: 10),
            ?content,
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: _button(
                dune != null,
                AppButtonKind.outline,
                cancelLabel ?? 'Batal'.tr,
                onCancel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _button(
                dune != null,
                confirmKind,
                confirmLabel,
                onConfirm,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static Widget _button(
    bool isDune,
    AppButtonKind kind,
    String label,
    VoidCallback? onPressed,
  ) => isDune
      ? DuneButton(
          kind: switch (kind) {
            AppButtonKind.primary => DuneButtonKind.primary,
            AppButtonKind.danger => DuneButtonKind.danger,
            AppButtonKind.soft || AppButtonKind.outline => DuneButtonKind.ghost,
          },
          label: label,
          onPressed: onPressed,
        )
      : AppButton(kind: kind, label: label, onPressed: onPressed);
}

/// Menampilkan dialog konfirmasi ya/tidak. Mengembalikan true hanya bila
/// pengguna menekan tombol aksi; batal atau ketuk di luar menghasilkan false.
Future<bool> showAppConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
  String? cancelLabel,
}) async {
  // Dune tidak memakai dialog bawaan: konfirmasinya lembar bawah.
  if (isDuneContext(context)) {
    return showDuneConfirm(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      danger: danger,
      cancelLabel: cancelLabel,
    );
  }
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      confirmKind: danger ? AppButtonKind.danger : AppButtonKind.primary,
      onCancel: () => Navigator.of(dialogContext).pop(false),
      onConfirm: () => Navigator.of(dialogContext).pop(true),
    ),
  );
  return result ?? false;
}
