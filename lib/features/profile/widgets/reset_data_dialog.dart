import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_hold_button.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_toast.dart';
import '../controllers/profile_controller.dart';

/// Konfirmasi "Hapus semua data": pengguna harus mengetik HAPUS. Dipakai Profil
/// klasik dan Dune; tampilannya mengikuti halaman pemanggil.
Future<void> confirmResetAllData(
  BuildContext context,
  ProfileController controller,
) async {
  final dune = DuneTokens.maybeOf(context);
  // Dune: tahan tombol 1,25 detik (W21). Lewat TalkBack tombol itu membuka
  // dialog ketik HAPUS yang sama dengan klasik.
  final confirmed = dune != null
      ? await showDuneSheet<bool>(
          context,
          title: 'Hapus semua data?'.tr,
          builder: (sheetContext) => _HoldDeleteBody(
            onTypedConfirm: () => _confirmTyped(sheetContext),
          ),
        )
      : await _confirmTyped(context);
  if (confirmed != true) return;
  await _runReset(context, controller);
}

/// Dialog ketik HAPUS; satu-satunya jalan di klasik dan jalan lewat TalkBack
/// di Dune.
Future<bool?> _confirmTyped(BuildContext context) async {
  final dune = DuneTokens.maybeOf(context);
  final confirmationController = TextEditingController();
  var canDelete = false;
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AppDialog(
        title: 'Hapus semua data?'.tr,
        message:
            'Tindakan ini menghapus seluruh data keuangan, pengaturan, dan kunci aman dari perangkat ini. Tindakan tidak dapat dibatalkan.'
                .tr,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    dune?.danger.withValues(alpha: 0.16) ?? AppColors.spendSoft,
                borderRadius: BorderRadius.circular(AppRadius.field),
              ),
              child: Icon(
                LucideIcons.trash2,
                color: dune?.danger ?? AppColors.spend,
                size: 24,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmationController,
              autofocus: true,
              style: dune == null ? AppText.body(size: 13) : null,
              decoration: dune != null
                  ? InputDecoration(
                      labelText: 'Ketik @word untuk melanjutkan'.trParams({
                        'word': 'HAPUS'.tr,
                      }),
                    )
                  : InputDecoration(
                      labelText: 'Ketik @word untuk melanjutkan'.trParams({
                        'word': 'HAPUS'.tr,
                      }),
                      labelStyle: AppText.body(size: 12, color: AppColors.ink2),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.field),
                        borderSide: const BorderSide(color: AppColors.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.field),
                        borderSide: const BorderSide(color: AppColors.line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.field),
                        borderSide: const BorderSide(color: AppColors.ink),
                      ),
                    ),
              onChanged: (value) =>
                  setDialogState(() => canDelete = value == 'HAPUS'.tr),
            ),
          ],
        ),
        confirmLabel: 'Hapus semua data'.tr,
        confirmKind: AppButtonKind.danger,
        onCancel: () => Navigator.of(dialogContext).pop(false),
        onConfirm: canDelete
            ? () => Navigator.of(dialogContext).pop(true)
            : null,
      ),
    ),
  );
  confirmationController.dispose();
  return confirmed;
}

Future<void> _runReset(
  BuildContext context,
  ProfileController controller,
) async {
  final reset = await controller.resetAllData();
  // Pindah ke masuk tidak butuh context: setelah reset, tema kembali ke klasik
  // dan halaman Dune pemanggil sudah terlepas sebelum baris ini jalan.
  if (reset) {
    Get.offAllNamed(AppRoutes.login);
    return;
  }
  if (!context.mounted) return;
  AppToast.show(
    context: context,
    title:
        controller.error.value ?? 'Gagal menghapus semua data. Coba lagi.'.tr,
    kind: ToastKind.error,
  );
}

/// Isi lembar Dune: peringatan dan tombol tahan. Dilepas sebelum penuh tidak
/// menghapus apa pun.
class _HoldDeleteBody extends StatelessWidget {
  const _HoldDeleteBody({required this.onTypedConfirm});

  final Future<bool?> Function() onTypedConfirm;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tindakan ini menghapus seluruh data keuangan, pengaturan, dan kunci aman dari perangkat ini. Tindakan tidak dapat dibatalkan.'
              .tr,
          style: DuneText.body(context, size: 14, color: tokens.textSoft),
        ),
        const SizedBox(height: 20),
        DuneHoldButton(
          label: 'Tahan untuk menghapus semua data'.tr,
          onConfirmed: () => Navigator.of(context).pop(true),
          onAccessibleConfirm: () async {
            final typed = await onTypedConfirm();
            if (typed == true && context.mounted) {
              Navigator.of(context).pop(true);
            }
          },
        ),
        const SizedBox(height: 10),
        Text(
          'Lepas sebelum penuh untuk membatalkan.'.tr,
          textAlign: TextAlign.center,
          style: DuneText.body(context, size: 12.5, color: tokens.textMuted),
        ),
        const SizedBox(height: 8),
        DuneButton(
          label: 'Batal'.tr,
          kind: DuneButtonKind.ghost,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
