import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/percent_rounding.dart';
import '../../../core/widgets/dune/dune_bloom_origin.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../drafts/widgets/drafts_banner.dart';
import '../../../core/widgets/dune/dune_sand.dart';
import '../../../core/widgets/dune/dune_words.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_warm_up.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/recorded_stamp.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../dashboard/models/dashboard_view_models.dart';
import '../../dashboard/models/expense_slice.dart';
import '../../profile/controllers/profile_controller.dart';
import '../../recap/widgets/recap_home_line.dart';
import '../../shell/controllers/main_shell_controller.dart';
import '../widgets/dune_home_gate.dart';
import '../widgets/over_limit_banner.dart';
import '../widgets/period_picker_sheet.dart';

/// Beranda tema Dune. Data dan urutannya sama dengan HomePage klasik.
class DuneHomePage extends StatelessWidget {
  const DuneHomePage({super.key});

  static void _openCategory(int id) =>
      Get.toNamed(AppRoutes.categoryDetail, arguments: {'categoryId': id});

  List<Widget> _content(
    BuildContext context,
    DashboardController controller,
    ResourceState<DashboardData> state,
  ) {
    if (state.status == ResourceStatus.error) {
      return [
        DunePanel(
          onImage: true,
          child: DuneMessage(
            icon: DuneIcons.peringatan,
            title: state.message ?? 'Gagal memuat dashboard.'.tr,
            action: DuneButton(
              label: 'Coba lagi'.tr,
              onPressed: controller.refreshDashboard,
            ),
          ),
        ),
      ];
    }
    final data = state.data;
    if (data == null) return const [];
    return [
      _SpendingPanel(slices: data.expenses),
      if (data.favorites.isNotEmpty) _Favorites(items: data.favorites),
      if (data.recent.isNotEmpty) _RecentPanel(items: data.recent),
      if (data.insight case final insight?)
        DunePanel(
          onImage: true,
          child: Row(
            children: [
              DuneIconDisc(
                icon: DuneIcons.laporan,
                color: DuneTokens.of(context).gold,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: DuneWords(
                  insight.message,
                  style: DuneText.body(
                    context,
                    size: 14,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();
    return Scaffold(
      // Beranda tidak punya isian teks; keyboard dari sheet tidak menggeser latar.
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _Backdrop(),
          SafeArea(
            bottom: false,
            child: Obx(() {
              final state = controller.state.value;
              final emptyPeriod =
                  !controller.hasTransactionsInPeriod.value &&
                  controller.hasAnyTransactions.value;
              final failed = state.status == ResourceStatus.error;
              final sections = _content(context, controller, state);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
                children: [
                  _Header(controller: controller),
                  const SizedBox(height: 10),
                  if (!failed)
                    DuneHomeGate(
                      summary: state.data?.summary,
                      range: controller.range.value,
                      onPickPeriod: () => PeriodPickerSheet.show(
                        classicContext(context),
                        controller,
                      ),
                    ),
                  const SizedBox(height: 18),
                  const _Shortcuts(),
                  const SizedBox(height: 18),
                  const OverLimitBanner(),
                  const RecapHomeLine(),
                  if (emptyPeriod && state.data != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        'Tidak ada transaksi pada periode ini. Coba pilih periode lain.'
                            .tr,
                        textAlign: TextAlign.center,
                        style: DuneText.body(
                          context,
                          size: 13,
                          color: DuneTokens.of(context).textSoft,
                        ),
                      ),
                    ),
                  for (final (i, section) in sections.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: FadeSlideIn(index: i + 1, child: section),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Gurun penuh di belakang gerbang, makin ke bawah makin tenang.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final base = tokens.background;
    final k = MediaQuery.sizeOf(context).width / 390;
    const dusk = Color(0xFF180B05);
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Letak gambar mengikuti prototipe: lebar 470, x -40, y -175 pada
          // bingkai 390 (DuneScene.beranda).
          Positioned(
            left: DuneScene.beranda.dx * k,
            top: DuneScene.beranda.dy * k,
            width: DuneScene.beranda.width * k,
            child: DuneImage(DuneScene.beranda.art, isDay: tokens.isDay),
          ),
          const Positioned.fill(child: DuneDust()),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.3, 0.58, 0.82, 1],
                colors: tokens.isDay
                    ? [
                        base.withValues(alpha: 0.3),
                        base.withValues(alpha: 0.14),
                        base.withValues(alpha: 0.36),
                        base.withValues(alpha: 0.78),
                        base,
                      ]
                    : [
                        dusk.withValues(alpha: 0.62),
                        dusk.withValues(alpha: 0.34),
                        dusk.withValues(alpha: 0.42),
                        base.withValues(alpha: 0.86),
                        base,
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileController>();
    final today = DateLabel.weekdayDate(DateTime.now());
    return Row(
      children: [
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                today,
                style: DuneText.body(
                  context,
                  size: 13,
                  color: DuneTokens.of(context).textSoft,
                ),
              ),
              Text(
                'Halo, @name'.trParams({'name': profile.greetingName}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.title(
                  context,
                  size: 22,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        DuneIconButton(
          onImage: true,
          icon: DuneIcons.kalender,
          label: 'Kalender'.tr,
          onPressed: () => Get.toNamed(AppRoutes.calendar),
        ),
        const SizedBox(width: 10),
        PendingDraftCount(
          builder: (context, count) => DuneIconButton(
            onImage: true,
            icon: DuneIcons.draf,
            badge: count,
            label: switch (count) {
              0 => 'Draf'.tr,
              1 => '1 draf menunggumu'.tr,
              _ => '@count draf menunggumu'.trParams({'count': '$count'}),
            },
            onPressed: () => Get.toNamed(AppRoutes.drafts),
          ),
        ),
      ],
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  static const _items = [
    ('Laporan', DuneIcons.laporan, AppRoutes.report),
    ('Tabungan', DuneIcons.tabungan, AppRoutes.goals),
    ('Berulang', DuneIcons.berulang, AppRoutes.recurring),
    ('Rekap', DuneIcons.rekap, AppRoutes.recaps),
  ];

  @override
  Widget build(BuildContext context) {
    // Empat pintasan sebaris; saat teks sangat diperbesar jadi dua per baris.
    final perRow = MediaQuery.textScalerOf(context).scale(10) > 16 ? 2 : 4;
    return Column(
      children: [
        for (var start = 0; start < _items.length; start += perRow) ...[
          if (start > 0) const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < perRow; i++)
                Expanded(
                  child: start + i < _items.length
                      ? _Shortcut(item: _items[start + i])
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.item});

  final (String, IconData, String) item;

  static DuneScene _sceneOf(String route) => switch (route) {
    AppRoutes.goals => DuneScene.tabungan,
    AppRoutes.recurring => DuneScene.berulang,
    AppRoutes.recaps => DuneScene.rekapDaftar,
    _ => const DuneScene.latar(),
  };

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final (label, icon, route) = item;
    return Semantics(
      button: true,
      label: label.tr,
      excludeSemantics: true,
      onTap: () => Get.toNamed(route),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Latar halaman tujuan dimuat sejak jari menyentuh.
        onTapDown: (_) => unawaited(duneWarmUpHere(context, _sceneOf(route))),
        onTap: () {
          // Halaman tujuan mekar dari kotak pintasan ini (W10).
          DuneBloomOrigin.mark(context);
          Get.toNamed(route);
        },
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.onImageBase,
              ),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.panelRim),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [tokens.glassTop, tokens.panelBottom],
                  ),
                ),
                child: Icon(
                  icon,
                  size: 26,
                  color: tokens.isDay ? tokens.accent : const Color(0xFFF2C48A),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DuneText.body(
                context,
                size: 12,
                height: 1.3,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pengeluaran per kategori: satu batang bersegmen, lalu lima terbesar.
class _SpendingPanel extends StatelessWidget {
  const _SpendingPanel({required this.slices});

  static const _limit = 5;

  final List<ExpenseSlice> slices;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final muted = DuneText.body(
      context,
      size: 14,
      height: 1.3,
      color: tokens.textMuted,
    );
    final spent = slices.fold<int>(0, (sum, slice) => sum + slice.amount) > 0;
    final percents = roundPercentages([
      for (final slice in slices) slice.amount.toDouble(),
    ]);
    Color colorOf(ExpenseSlice slice) =>
        DuneCategory.color(tokens, slice.colorValue);

    return DunePanel(
      onImage: true,
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DuneSectionTitle(
            'Ke mana uangmu pergi'.tr,
            action: spent ? 'Detail'.tr : null,
            onAction: () => Get.toNamed(AppRoutes.report),
          ),
          if (!spent)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada pengeluaran pada periode ini.'.tr,
                style: muted,
              ),
            )
          else ...[
            const SizedBox(height: 4),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 16,
                  child: Row(
                    spacing: 3,
                    children: [
                      for (final slice in slices)
                        Expanded(
                          flex: (slice.percent * 10).ceil(),
                          child: ColoredBox(
                            color: colorOf(slice),
                            child: const SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            for (final (i, slice) in slices.take(_limit).indexed)
              MergeSemantics(
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: () => DuneHomePage._openCategory(slice.categoryId),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorOf(slice),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 5,
                            child: Text(
                              slice.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DuneText.body(
                                context,
                                size: 14,
                                height: 1.3,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('${percents[i]}%', style: muted),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 4,
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: DuneRowAmount(formatIdr(slice.amount)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (slices.length > _limit)
              Padding(
                padding: const EdgeInsets.only(left: 19, bottom: 6),
                child: Text(
                  '+@count kategori lain'.trParams({
                    'count': '${slices.length - _limit}',
                  }),
                  style: muted.copyWith(fontSize: 13),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Favorites extends StatelessWidget {
  const _Favorites({required this.items});

  final List<CategoryCardData> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
        child: DuneSectionTitle('Kategori favorit'.tr),
      ),
      for (var i = 0; i < items.length; i += 2)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Expanded(child: _FavoriteCard(item: items[i])),
                Expanded(
                  child: i + 1 < items.length
                      ? _FavoriteCard(item: items[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.item});

  final CategoryCardData item;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = DuneCategory.color(tokens, item.colorValue);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => DuneHomePage._openCategory(item.categoryId),
          child: DunePanel(
            onImage: true,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DuneIconDisc(
                  icon: DuneCategory.icon(item.iconKey),
                  color: color,
                  size: 36,
                ),
                const SizedBox(height: 10),
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(
                    context,
                    size: 12.5,
                    height: 1.3,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                DuneRowAmount(formatIdr(item.amount)),
                const SizedBox(height: 10),
                DuneMeter(
                  value: item.sharePercent / 100,
                  height: 5,
                  color: color,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentPanel extends StatelessWidget {
  const _RecentPanel({required this.items});

  final List<RecentTransactionItem> items;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DunePanel(
      onImage: true,
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
      child: Column(
        children: [
          DuneSectionTitle(
            'Transaksi terbaru'.tr,
            action: 'Semua'.tr,
            onAction: () {
              if (Get.isRegistered<MainShellController>()) {
                Get.find<MainShellController>().select(1);
              }
            },
          ),
          for (final (i, item) in items.indexed)
            RecordedStamp(
              key: ValueKey(item.id),
              transactionId: item.id,
              color: item.isIncome ? tokens.earn : tokens.accent,
              child: DuneRow(
                first: i == 0,
                leading: DuneIconDisc(
                  icon: item.isIncome
                      ? DuneIcons.masuk
                      : DuneCategory.icon(item.iconKey),
                  color: item.isIncome
                      ? tokens.earn
                      : DuneCategory.color(tokens, item.colorValue),
                ),
                title: item.title,
                subtitle:
                    '${item.categoryName}, ${DateLabel.relativeDay(item.date)}',
                trailing: DuneRowAmount(
                  formatIdr(item.amount),
                  isIncome: item.isIncome,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
