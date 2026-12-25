import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constant/domain_enums.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/auth_scaffold.dart';
import '../controllers/auth_controller.dart';
import '../widgets/dune_auth.dart';
import '../widgets/dune_auth_screens.dart';

/// Halaman Setup Biometrik sesuai mockup 3:
/// - Background dark ink
/// - KUNCI 02 / 02 di atas
/// - Ikon sidik jari di lingkaran paper di tengah
/// - Bottom sheet: Pasang kunci dulu.
/// - Teks privasi menegaskan app tidak menyimpan data sidik jari
/// - Tombol Verifikasi biometrik & Pakai PIN
/// - Biometrik baru dianggap aktif setelah verifikasi berhasil
class BiometricSetupPage extends StatelessWidget {
  const BiometricSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    Future<void> verify() async {
      final success = await auth.setupBiometric();
      if (success) Get.offAllNamed(AppRoutes.home);
    }

    Future<void> usePin() async {
      // Biometrik tidak diaktifkan bila memilih PIN
      await auth.setBiometricEnabled(false);
      Get.offAllNamed(AppRoutes.pinCreate);
    }

    return Obx(() {
      final status = auth.biometricStatus.value;
      final busy = status == BiometricStatus.authenticating;
      final failed = status == BiometricStatus.failed;
      return AuthModeSwitch(
        dune: (_) => DuneBiometricSetupScreen(
          busy: busy,
          failed: failed,
          onVerify: verify,
          onUsePin: usePin,
        ),
        classic: (context) => _classic(context, auth, busy, failed),
      );
    });
  }

  Widget _classic(
    BuildContext context,
    AuthController auth,
    bool busy,
    bool failed,
  ) {
    {
      return AuthScaffold(
        icon: LucideIcons.fingerprint,
        duneIcon: DuneIcons.sidikjari,
        kicker: 'KUNCI'.tr,
        step: '02 / 02',
        title: 'Pasang kunci dulu.'.tr,
        description:
            'Verifikasi biometrik sekali. Angka tidak akan tampil sebelum kamu lolos. Tally tidak menyimpan data sidik jari/wajah — itu urusan sistem operasi.'
                .tr,
        failed: failed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (failed) ...[
              Text(
                'Verifikasi gagal. Silakan coba lagi.'.tr,
                style: Skin.of(context).body(
                  context,
                  size: 12,
                  color: Skin.of(context).alert,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
            ],
            AppButton(
              icon: LucideIcons.fingerprint,
              label: busy ? 'Memverifikasi...'.tr : 'Verifikasi biometrik'.tr,
              onPressed: busy
                  ? null
                  : () async {
                      final success = await auth.setupBiometric();
                      if (success && context.mounted) {
                        Get.offAllNamed(AppRoutes.home);
                      }
                    },
            ),
            const SizedBox(height: 10),
            AppButton(
              kind: AppButtonKind.outline,
              label: 'Perangkat tanpa biometrik? Pakai PIN'.tr,
              onPressed: busy
                  ? null
                  : () async {
                      // Biometrik tidak diaktifkan bila memilih PIN
                      await auth.setBiometricEnabled(false);
                      if (context.mounted) {
                        Get.offAllNamed(AppRoutes.pinCreate);
                      }
                    },
            ),
          ],
        ),
      );
    }
  }
}
