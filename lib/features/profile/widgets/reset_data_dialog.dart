import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/dune/dune_tokens.dart';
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
  if (confirmed != true) return;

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
