import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';

/// Pintasan ke fitur penting yang juga ada di Profil. Lima kartu dalam satu
/// baris; saat teks diperbesar jadi tiga per baris supaya label tidak terpotong.
/// Profil tetap menjadi daftar lengkap.
class HomeShortcuts extends StatelessWidget {
  const HomeShortcuts({super.key});

  static final _items = <(String, IconData, Color, String)>[
    ('Laporan', LucideIcons.chartPie, AppColors.accent, AppRoutes.report),
    ('Tabungan', LucideIcons.piggyBank, AppColors.earn, AppRoutes.goals),
    ('Berulang', LucideIcons.repeat, AppColors.catBills, AppRoutes.recurring),
    ('Rekap', LucideIcons.chartColumn, AppColors.catFood, AppRoutes.recaps),
    (
      'Kalender',
      LucideIcons.calendarDays,
      AppColors.catHealth,
      AppRoutes.calendar,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final perRow = MediaQuery.textScalerOf(context).scale(10) > 11.5 ? 3 : 5;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.gap),
      child: Column(
        children: [
          for (var start = 0; start < _items.length; start += perRow) ...[
            if (start > 0) const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < perRow; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: start + i < _items.length
                        ? _ShortcutCard(item: _items[start + i])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({required this.item});

  final (String, IconData, Color, String) item;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color, route) = item;
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Get.toNamed(route);
        },
        child: Semantics(
          button: true,
          label: label.tr,
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.22)),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(height: 7),
                Text(
                  label.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(size: 11, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
