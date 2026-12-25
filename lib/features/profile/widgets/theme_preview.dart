import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/display_name.dart';
import '../controllers/profile_controller.dart';

/// Beranda mini untuk pilihan tema. Hanya hiasan: angkanya contoh, ukuran
/// hurufnya tetap, dan tidak dibacakan pembaca layar.
class ThemePreview extends StatelessWidget {
  const ThemePreview(this.appearance, {super.key});

  final Appearance appearance;

  static const _amount = 'Rp 3.420.000';

  /// "Halo, Ikzy": nama tampilan pengguna, atau "Friend" bila belum diisi.
  static String get _hello => 'Halo, @name'.trParams({
    'name': DisplayName.greeting(
      Get.isRegistered<ProfileController>()
          ? Get.find<ProfileController>().displayName.value
          : null,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 116,
            height: 172,
            child: appearance.isDune
                ? _dune(appearance == Appearance.duneDay)
                : _classic(),
          ),
        ),
      ),
    );
  }

  Widget _classic() {
    Widget line(double width, double alpha) => Container(
      width: width,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return ColoredBox(
      color: AppColors.paper,
      // Baris contoh boleh terpotong tepi bawah, seperti layar sungguhan.
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _hello,
              maxLines: 1,
              softWrap: false,
              style: AppText.display(size: 14),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 11, 8, 11),
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saldo'.tr,
                    style: AppText.body(size: 9, color: AppColors.paper),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _amount,
                      maxLines: 1,
                      style: AppText.display(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: AppColors.paper,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final width in const [44.0, 34.0, 50.0])
              Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [line(width, 0.8), line(22, 0.5)],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dune(bool isDay) {
    final tokens = isDay ? DuneTokens.day : DuneTokens.night;
    TextStyle style(double size, FontWeight weight) => TextStyle(
      fontFamily: DuneTheme.fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: tokens.text,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: tokens.background),
        DuneImage(
          isDay ? DuneArt.desert : DuneArt.wormGiant,
          isDay: isDay,
          alignment: Alignment.topCenter,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.4, 0.74],
              colors: [
                tokens.background.withValues(alpha: 0),
                tokens.background,
              ],
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          top: 14,
          child: Text(_hello, style: style(12, FontWeight.w700)),
        ),
        Positioned(
          left: 10,
          right: 10,
          bottom: 8,
          child: Container(
            padding: const EdgeInsets.fromLTRB(9, 9, 8, 9),
            decoration: BoxDecoration(
              color: isDay ? const Color(0xB8FFFAF0) : const Color(0xB83C281A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Saldo'.tr, style: style(9, FontWeight.w500)),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _amount,
                    maxLines: 1,
                    style: style(12.5, FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
