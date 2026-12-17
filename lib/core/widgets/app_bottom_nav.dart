import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../utils/haptics.dart';
import 'fab_hold_menu.dart';

/// Indeks tab (0..3) di bawah posisi [x] pada nav selebar [width] yang
/// menyisakan [fabGap] di tengah untuk tombol tambah. Di atas celah FAB,
/// tab terdekat yang dipilih.
int navTabIndexForX(double x, double width, double fabGap) {
  final slot = (width - fabGap) / 4;
  if (slot <= 0) return 0;
  final centerLeft = slot * 2;
  if (x < centerLeft) return (x / slot).floor().clamp(0, 1);
  if (x < centerLeft + fabGap) {
    return x < centerLeft + fabGap / 2 ? 1 : 2;
  }
  return (2 + (x - centerLeft - fabGap) / slot).floor().clamp(2, 3);
}

/// Bottom navigation melayang dengan tombol tambah di tengah (spec §3.14).
/// Indeks tab: 0 Beranda, 1 Transaksi, 2 Anggaran, 3 Profil.
class AppBottomNav extends StatefulWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.onAdd,
    this.fabMenu,
    this.fabHint,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  /// Pilihan menu saat FAB ditahan. Null = FAB hanya bisa diketuk.
  final List<FabMenuItem>? fabMenu;

  /// Petunjuk yang melayang di atas FAB (mis. FabHoldHint).
  final Widget? fabHint;

  static const double fabGap = 74;

  @override
  State<AppBottomNav> createState() => _AppBottomNavState();
}

class _AppBottomNavState extends State<AppBottomNav> {
  /// Tab yang sedang terangkat di bawah jari; null bila tidak menyeret.
  int? _lifted;

  void _liftTo(double x, double width) {
    final index = navTabIndexForX(x, width, AppBottomNav.fabGap);
    if (index == _lifted) return;
    if (_lifted == null) {
      AppHaptics.lift();
    } else {
      AppHaptics.sel();
    }
    setState(() => _lifted = index);
  }

  void _drop({required bool commit}) {
    final index = _lifted;
    setState(() => _lifted = null);
    if (commit && index != null && index != widget.currentIndex) {
      widget.onSelect(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.currentIndex;
    final onSelect = widget.onSelect;
    final onAdd = widget.onAdd;
    return SizedBox(
      height: AppSpacing.navHeight + AppSpacing.fabOverflow,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: AppSpacing.navInset,
            right: AppSpacing.navInset,
            bottom: AppSpacing.navInset,
            height: AppSpacing.navHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.nav),
                border: Border.all(color: AppColors.line),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x241A2724),
                    blurRadius: 30,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, box) => GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: (d) =>
                      _liftTo(d.localPosition.dx, box.maxWidth),
                  onHorizontalDragUpdate: (d) =>
                      _liftTo(d.localPosition.dx, box.maxWidth),
                  onHorizontalDragEnd: (_) => _drop(commit: true),
                  onHorizontalDragCancel: () => _drop(commit: false),
                  child: Row(
                    children: [
                      _NavButton(
                        label: 'Beranda'.tr,
                        icon: LucideIcons.house,
                        selected: currentIndex == 0,
                        lifted: _lifted == 0,
                        onTap: () => onSelect(0),
                      ),
                      _NavButton(
                        label: 'Transaksi'.tr,
                        icon: LucideIcons.listOrdered,
                        selected: currentIndex == 1,
                        lifted: _lifted == 1,
                        onTap: () => onSelect(1),
                      ),
                      const SizedBox(width: AppBottomNav.fabGap),
                      _NavButton(
                        label: 'Anggaran'.tr,
                        icon: LucideIcons.chartPie,
                        selected: currentIndex == 2,
                        lifted: _lifted == 2,
                        onTap: () => onSelect(2),
                      ),
                      _NavButton(
                        label: 'Profil'.tr,
                        icon: LucideIcons.user,
                        selected: currentIndex == 3,
                        lifted: _lifted == 3,
                        onTap: () => onSelect(3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: _AddButton(onTap: onAdd, menu: widget.fabMenu),
          ),
          if (widget.fabHint != null)
            Positioned(top: 0, child: widget.fabHint!),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.lifted,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;

  /// Sedang terangkat di bawah jari saat menyeret di nav.
  final bool lifted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final color = selected || lifted ? AppColors.ink : AppColors.mut;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.smallButton),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                scale: lifted ? 1.14 : 1,
                child: AnimatedContainer(
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected || lifted
                        ? AppColors.paper2
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.smallButton),
                    boxShadow: lifted
                        ? [
                            BoxShadow(
                              color: AppColors.ink.withValues(alpha: 0.16),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: AppText.body(
                  size: 10,
                  weight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap, this.menu});

  final VoidCallback onTap;
  final List<FabMenuItem>? menu;

  @override
  Widget build(BuildContext context) {
    final items = menu;
    final label = 'Tambah transaksi'.tr;
    if (items == null || items.isEmpty) {
      return Semantics(button: true, label: label, child: _fab(onTap));
    }
    return Semantics(
      button: true,
      label: label,
      // Menu bisa dipakai tanpa gestur tahan lewat aksi semantik.
      customSemanticsActions: {
        for (final item in items)
          CustomSemanticsAction(label: item.label): item.onSelected,
      },
      child: FabHoldMenuButton(
        items: items,
        onTap: onTap,
        builder: (context, tap) => _fab(tap),
      ),
    );
  }

  Widget _fab(VoidCallback onTap) => Container(
    width: AppSpacing.fabSize,
    height: AppSpacing.fabSize,
    decoration: BoxDecoration(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(AppRadius.fab),
      border: Border.all(color: AppColors.paper, width: 4),
      boxShadow: const [
        BoxShadow(
          color: Color(0x590E5E55),
          blurRadius: 22,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.fab),
        onTap: onTap,
        child: const Icon(LucideIcons.plus, color: Colors.white, size: 24),
      ),
    ),
  );
}
