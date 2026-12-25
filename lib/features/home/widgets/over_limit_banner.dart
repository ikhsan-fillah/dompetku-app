import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/skin.dart';
import '../../../core/utils/formatter.dart';
import '../../budget/controllers/budget_controller.dart';
import '../../budget/models/budget_view_model.dart';
import '../../shell/controllers/main_shell_controller.dart';

/// Peringatan di Beranda saat ada anggaran aktif yang sudah terlampaui.
/// Diketuk membuka tab Anggaran. Tidak tampil bila semuanya masih aman.
class OverLimitBanner extends StatelessWidget {
  const OverLimitBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<BudgetController>()) return const SizedBox.shrink();
    final controller = Get.find<BudgetController>();
    return Obx(() {
      final over = [
        for (final item
            in controller.state.value.data ?? const <BudgetViewModel>[])
          if (item.remaining < 0) item,
      ];
      if (over.isEmpty) return const SizedBox.shrink();
      return _Banner(over: over);
    });
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.over});

  final List<BudgetViewModel> over;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final single = over.length == 1 ? over.first : null;
    final title = single == null
        ? '@count anggaran lewat batas'.trParams({'count': '${over.length}'})
        : 'Belanja lewat batas: @name'.trParams({'name': single.budget.name});
    final detail = single == null
        ? null
        : 'Lewat @amount dari batas'.trParams({
            'amount': formatIdr(-single.remaining),
          });
    void open() {
      // Satu anggaran: buka halaman Tanda cacing. Beberapa: pilih dari tab
      // Anggaran.
      if (single?.budget.id case final id?) {
        Get.toNamed(AppRoutes.wormAlert, arguments: {'budgetId': id});
        return;
      }
      if (Get.isRegistered<MainShellController>()) {
        Get.find<MainShellController>().select(2);
      }
    }

    if (skin.isDune) {
      return _DuneBanner(
        title: single == null ? title : 'Belanja lewat batas'.tr,
        detail: single == null
            ? 'Ketuk untuk melihat anggarannya'.tr
            : '@amount di atas anggaran'.trParams({
                'amount': formatIdr(-single.remaining),
              }),
        onTap: open,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: skin.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(skin.isDune ? 18 : 10),
          side: BorderSide(color: skin.alert.withValues(alpha: 0.55)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(skin.isDune ? 18 : 10),
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(LucideIcons.triangleAlert, size: 20, color: skin.alert),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: skin.body(
                          context,
                          size: 13.5,
                          weight: FontWeight.w700,
                        ),
                      ),
                      if (detail != null)
                        Text(
                          detail,
                          style: skin.body(
                            context,
                            size: 12,
                            color: skin.alert,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, size: 18, color: skin.mut),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Spanduk Dune: panel merah tua 92 tinggi dengan jam pasir miring 14° yang
/// hampir habis di kanan (prototipe `DuneBeranda`).
class _DuneBanner extends StatelessWidget {
  const _DuneBanner({
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: true,
        label: '$title. $detail',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ClipRRect(
            key: const ValueKey('dune-over-banner'),
            borderRadius: BorderRadius.circular(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 92),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [Color(0xFF4A150A), Color(0xFF9C3A18)],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -4,
                    top: -44,
                    width: 144,
                    height: 198,
                    child: Transform.rotate(
                      angle: 14 * 3.141592653589793 / 180,
                      child: ExcludeSemantics(
                        child: Image.asset(
                          DuneArt.hourglass(0.05),
                          key: const ValueKey('banner-hourglass'),
                          fit: BoxFit.contain,
                          cacheWidth: 432,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 130, 14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              size: 16,
                              weight: FontWeight.w700,
                              color: const Color(0xFFFBEBD6),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              size: 13,
                              color: const Color(0xFFF3C3A6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
