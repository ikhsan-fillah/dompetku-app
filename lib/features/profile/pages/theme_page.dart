import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../widgets/theme_preview.dart';

/// Pilih tema: Tally klasik, Dune Malam, atau Dune Siang. Halaman ini sendiri
/// ikut berganti tampilan begitu pilihan diketuk.
class ThemePage extends StatelessWidget {
  const ThemePage({super.key});

  static String _description(Appearance appearance) => switch (appearance) {
    Appearance.classic =>
      'Tema bawaan. Kertas dan tinta, tampilan yang kamu pakai sekarang.'.tr,
    Appearance.duneNight =>
      'Gurun Arrakis yang gelap, dengan kaca dan cacing pasir.'.tr,
    Appearance.duneDay =>
      'Gurun yang terang, lebih mudah dibaca di luar ruangan.'.tr,
  };

  static String get _note =>
      'Hanya tampilannya yang berganti. Catatan, anggaran, dan draf tetap sama di semua tema.'
          .tr;

  static Future<void> _select(Appearance appearance) async {
    AppHaptics.sel();
    final saved = await Get.find<AppearanceService>().select(appearance);
    if (!saved) {
      AppToast.show(title: 'Gagal menyimpan tema.'.tr, kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, current) => current.isDune
        ? DuneScope(
            isDay: current == Appearance.duneDay,
            child: _DuneThemeView(current: current),
          )
        : _ClassicThemeView(current: current),
  );
}

class _ClassicThemeView extends StatelessWidget {
  const _ClassicThemeView({required this.current});

  final Appearance current;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTitleBar(title: 'Tema'.tr),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: [
                  for (final option in Appearance.values)
                    _OptionSemantics(
                      option: option,
                      selected: option == current,
                      child: AppCard(
                        onTap: () => ThemePage._select(option),
                        child: _OptionRow(
                          option: option,
                          titleStyle: AppText.body(
                            size: 16,
                            weight: FontWeight.w700,
                          ),
                          bodyStyle: AppText.body(
                            size: 13,
                            color: AppColors.ink2,
                            height: 1.45,
                          ),
                          mark: _Mark(
                            selected: option == current,
                            active: AppColors.accent,
                            idle: AppColors.mut,
                          ),
                        ),
                      ),
                    ),
                  Text(
                    ThemePage._note,
                    style: AppText.body(
                      size: 12.5,
                      color: AppColors.ink2,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DuneThemeView extends StatelessWidget {
  const _DuneThemeView({required this.current});

  final Appearance current;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DunePage(
      title: 'Tema'.tr,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          for (final option in Appearance.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _OptionSemantics(
                option: option,
                selected: option == current,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ThemePage._select(option),
                  child: DunePanel(
                    radius: 26,
                    selected: option == current,
                    padding: const EdgeInsets.fromLTRB(12, 12, 18, 12),
                    child: _OptionRow(
                      option: option,
                      titleStyle: DuneText.title(context, size: 18),
                      bodyStyle: DuneText.body(
                        context,
                        size: 13.5,
                        color: tokens.textSoft,
                      ),
                      mark: _Mark(
                        selected: option == current,
                        active: tokens.accent,
                        idle: const Color(0xFF8A7867),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              ThemePage._note,
              style: DuneText.body(
                context,
                size: 14,
                height: 1.5,
                color: tokens.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionSemantics extends StatelessWidget {
  const _OptionSemantics({
    required this.option,
    required this.selected,
    required this.child,
  });

  final Appearance option;
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: child,
    ),
  );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.titleStyle,
    required this.bodyStyle,
    required this.mark,
  });

  final Appearance option;
  final TextStyle titleStyle;
  final TextStyle bodyStyle;
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ThemePreview(option),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(option.label.tr, style: titleStyle),
              const SizedBox(height: 5),
              Text(ThemePage._description(option), style: bodyStyle),
            ],
          ),
        ),
        const SizedBox(width: 12),
        mark,
      ],
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({
    required this.selected,
    required this.active,
    required this.idle,
  });

  final bool selected;
  final Color active;
  final Color idle;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: selected ? active : idle,
        width: selected ? 7 : 2,
      ),
    ),
  );
}
