import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/balance_privacy_service.dart';

/// Membangun ulang anaknya saat pilihan "sembunyikan saldo" berubah. Tanpa
/// layanan terdaftar (mis. tes halaman lama) nominal selalu tampil.
class PrivacyBuilder extends StatelessWidget {
  const PrivacyBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool hidden) builder;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<BalancePrivacyService>()) {
      return builder(context, false);
    }
    final service = Get.find<BalancePrivacyService>();
    return Obx(() => builder(context, service.hidden.value));
  }
}

/// Teks pengganti nominal yang disembunyikan; pembaca layar tidak membaca titik.
class HiddenAmountText extends StatelessWidget {
  const HiddenAmountText({super.key, required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text(
    BalancePrivacyService.mask,
    maxLines: 1,
    style: style,
    semanticsLabel: 'Saldo disembunyikan'.tr,
  );
}

/// Ikon mata untuk menyembunyikan atau menampilkan nominal di kartu saldo.
class BalanceEyeButton extends StatelessWidget {
  const BalanceEyeButton({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<BalancePrivacyService>()) {
      return const SizedBox.shrink();
    }
    final service = Get.find<BalancePrivacyService>();
    return PrivacyBuilder(
      builder: (context, hidden) => IconButton(
        tooltip: hidden ? 'Tampilkan saldo'.tr : 'Sembunyikan saldo'.tr,
        onPressed: service.toggle,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(
          hidden ? LucideIcons.eyeOff : LucideIcons.eye,
          color: color,
          size: 20,
        ),
      ),
    );
  }
}
