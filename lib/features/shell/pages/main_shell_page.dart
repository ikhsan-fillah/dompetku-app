import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/dune/dune_icons.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constant/domain_enums.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/dune/dune_nav_bar.dart';
import '../../../core/widgets/dune/dune_recede.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_warm_up.dart';
import '../../../core/widgets/fab_hold_hint.dart';
import '../../../core/widgets/fab_hold_menu.dart';
import '../../receipt/services/receipt_image_picker.dart';
import '../../budget/views/budget_page.dart';
import '../../budget/views/dune_budget_page.dart';
import '../../home/pages/dune_home_page.dart';
import '../../home/pages/home_page.dart';
import '../../profile/pages/dune_profile_page.dart';
import '../../profile/services/profile_cover_service.dart';
import '../../profile/pages/profile_page.dart';
import '../../transaction/controllers/transaction_controller.dart';
import '../../transaction/pages/dune_transaction_list_page.dart';
import '../../transaction/pages/transaction_list_page.dart';
import '../../transaction/widgets/transaction_form_sheet.dart';
import '../controllers/main_shell_controller.dart';

class MainShellPage extends GetView<MainShellController> {
  const MainShellPage({super.key});

  static const _homeTab = 0;
  static const _transactionTab = 1;
  static const _budgetTab = 2;
  static const _profileTab = 3;

  Widget _classicTab(int index) => SafeArea(
    bottom: false,
    child: switch (index) {
      _homeTab => const HomePage(),
      _transactionTab => const TransactionListPage(),
      _budgetTab => const BudgetPage(),
      _ => const ProfilePage(),
    },
  );

  @override
  Widget build(BuildContext context) {
    final fabMenu = [
      FabMenuItem(
        label: 'Foto Struk'.tr,
        icon: LucideIcons.scanLine,
        onSelected: () =>
            showTransactionSheet(context, autoScan: ReceiptImageSource.camera),
      ),
      FabMenuItem(
        label: 'Input Manual'.tr,
        icon: LucideIcons.pencil,
        onSelected: () => showTransactionSheet(context),
      ),
      FabMenuItem(
        label: 'Transfer'.tr,
        icon: LucideIcons.arrowLeftRight,
        onSelected: () => showTransactionSheet(
          context,
          paymentMethod: PaymentMethod.bankTransfer,
        ),
      ),
      FabMenuItem(
        label: 'Berulang'.tr,
        icon: LucideIcons.repeat,
        onSelected: () =>
            Get.toNamed(AppRoutes.recurring, arguments: {'openAdd': true}),
      ),
    ];
    // Dune: empat tetes di busur, urut Pindai, Catat manual, Berulang, Transfer.
    final duneFabMenu = [
      FabMenuItem(
        label: 'Pindai struk'.tr,
        icon: DuneIcons.pindai,
        onSelected: () =>
            showTransactionSheet(context, autoScan: ReceiptImageSource.camera),
      ),
      FabMenuItem(
        label: 'Catat manual'.tr,
        icon: DuneIcons.tambah,
        onSelected: () => showTransactionSheet(context),
      ),
      FabMenuItem(
        label: 'Berulang'.tr,
        icon: DuneIcons.berulang,
        onSelected: () =>
            Get.toNamed(AppRoutes.recurring, arguments: {'openAdd': true}),
      ),
      FabMenuItem(
        label: 'Transfer'.tr,
        icon: DuneIcons.transfer,
        onSelected: () => showTransactionSheet(
          context,
          paymentMethod: PaymentMethod.bankTransfer,
        ),
      ),
    ];
    return AppearanceBuilder(
      builder: (_, appearance) => Obx(() {
        final tab = controller.tabIndex.value;
        final fabHint = FabHoldHint(enabled: tab == _homeTab);
        return PopScope(
          canPop: tab == _homeTab,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            // Tombol kembali Android: lepas dulu filter Transaksi yang aktif,
            // baru pindah tab.
            if (tab == _transactionTab &&
                Get.isRegistered<TransactionController>()) {
              final transactions = Get.find<TransactionController>();
              if (transactions.hasCriteria) {
                transactions.resetCriteria();
                return;
              }
            }
            controller.select(_homeTab);
          },
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: appearance.isDune
                ? _DuneBody(
                    isDay: appearance == Appearance.duneDay,
                    tab: tab,
                    page: switch (tab) {
                      _homeTab => const DuneHomePage(),
                      _transactionTab => const DuneTransactionListPage(),
                      _budgetTab => const DuneBudgetPage(),
                      _profileTab => const DuneProfilePage(),
                      // Belum punya versi Dune.
                      _ => null,
                    },
                    classicPage: () => _classicTab(tab),
                    nav: DuneNavBar(
                      currentIndex: tab,
                      onSelect: controller.select,
                      onAdd: () => showTransactionSheet(context),
                      fabMenu: duneFabMenu,
                      fabHint: fabHint,
                    ),
                  )
                : Stack(
                    children: [
                      _classicTab(tab),
                      _NavSlot(
                        child: AppBottomNav(
                          currentIndex: tab,
                          onSelect: controller.select,
                          onAdd: () => showTransactionSheet(context),
                          fabMenu: fabMenu,
                          fabHint: fabHint,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      }),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({required this.child, this.dune = false});

  final Widget child;

  /// Tema Dune: batang 12 dari kiri dan kanan, 18 dari bawah (prototipe).
  final bool dune;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: dune
        ? Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              // Di perangkat dengan gestur sistem, batang naik secukupnya.
              18 + math.max(0, MediaQuery.viewPaddingOf(context).bottom - 10),
            ),
            child: child,
          )
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: child,
            ),
          ),
  );
}

/// Tab dan navigasi tema Dune. Tab yang belum punya versi Dune tetap klasik,
/// dan navigasinya memakai warna Siang supaya terbaca di atas kertas terang.
class _DuneBody extends StatefulWidget {
  const _DuneBody({
    required this.isDay,
    required this.tab,
    required this.page,
    required this.classicPage,
    required this.nav,
  });

  final bool isDay;
  final int tab;
  final Widget? page;
  final Widget Function() classicPage;
  final Widget nav;

  @override
  State<_DuneBody> createState() => _DuneBodyState();
}

class _DuneBodyState extends State<_DuneBody>
    with SingleTickerProviderStateMixin {
  /// Navigasi mengecil saat halaman digulir ke bawah.
  final _compact = ValueNotifier<bool>(false);

  /// Tab yang sudah pernah dibuka tetap hidup: posisi gulir, filter, dan
  /// gambarnya tidak dibangun ulang tiap pindah.
  final _pages = <int, Widget?>{};

  late final _enter = AnimationController(
    vsync: this,
    duration: _switchDuration,
    value: 1,
  )..addStatusListener(_onEntered);

  static const _switchDuration = Duration(milliseconds: 200);

  /// Tab yang masih tampak di bawah tab baru selama pergantian.
  int? _leaving;

  @override
  void initState() {
    super.initState();
    _pages[widget.tab] = widget.page;
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmUp());
  }

  /// Muat latar tab lain setelah tab pertama tampil.
  void _warmUp() {
    if (!mounted || widget.page == null) return;
    for (final scene in [DuneScene.transaksi, DuneScene.anggaran]) {
      unawaited(duneWarmUp(context, scene, isDay: widget.isDay));
    }
    // Sampul pertama Profil; foto sendiri dibiarkan dimuat oleh halamannya.
    if (!Get.isRegistered<ProfileCoverService>()) return;
    final covers = Get.find<ProfileCoverService>();
    final cover = covers.order.first;
    if (cover.art case final art?) {
      final scene = DuneScene(
        art: art,
        width: 390 * covers.frameOf(cover).zoom,
      );
      unawaited(duneWarmUp(context, scene, isDay: widget.isDay));
    }
  }

  void _onEntered(AnimationStatus status) {
    if (status == AnimationStatus.completed && _leaving != null) {
      setState(() => _leaving = null);
    }
  }

  @override
  void didUpdateWidget(_DuneBody old) {
    super.didUpdateWidget(old);
    _pages[widget.tab] = widget.page;
    if (old.tab == widget.tab) return;
    _compact.value = false;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _leaving = null;
      _enter.value = 1;
    } else {
      _leaving = old.tab;
      _enter.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _compact.dispose();
    super.dispose();
  }

  Widget _slot(int index) {
    final active = index == widget.tab;
    final visible = active || index == _leaving;
    final page = _pages[index];
    final opacity = _enter.drive(CurveTween(curve: Curves.easeOutCubic));
    return KeyedSubtree(
      key: ValueKey('tab-$index'),
      child: Offstage(
        offstage: !visible,
        child: TickerMode(
          enabled: visible,
          child: IgnorePointer(
            ignoring: !active,
            child: ExcludeSemantics(
              excluding: !active,
              child: ExcludeFocus(
                excluding: !active,
                // Tiap tab punya gulirnya sendiri.
                child: PrimaryScrollController.none(
                  child: FadeTransition(
                    opacity: active ? opacity : kAlwaysCompleteAnimation,
                    child: ScaleTransition(
                      scale: active
                          ? opacity.drive(Tween(begin: 1.02, end: 1.0))
                          : kAlwaysCompleteAnimation,
                      child: page == null
                          ? ColoredBox(
                              color: AppColors.paper,
                              child: widget.classicPage(),
                            )
                          : DuneScope(
                              isDay: widget.isDay,
                              recede: false,
                              child: page,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDay = widget.isDay;
    final dunePage = widget.page;
    // Tab lama di bawah, tab aktif paling atas; kuncinya menjaga keadaan.
    final order = [
      for (final index in _pages.keys)
        if (index != widget.tab && index != _leaving) index,
      if (_leaving case final leaving? when leaving != widget.tab) leaving,
      widget.tab,
    ];
    return DuneRecedeHost(
      child: Stack(
        children: [
          Positioned.fill(
            child: DuneNavScrollListener(
              compact: _compact,
              child: Stack(
                fit: StackFit.expand,
                children: [for (final index in order) _slot(index)],
              ),
            ),
          ),
          DuneScope(
            isDay: isDay || dunePage == null,
            recede: false,
            child: Stack(
              children: [
                if (dunePage != null) const _NavFade(),
                _NavSlot(
                  dune: true,
                  child: DuneNavShrink(compact: _compact, child: widget.nav),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Isi halaman memudar sebelum mencapai navigasi.
class _NavFade extends StatelessWidget {
  const _NavFade();

  @override
  Widget build(BuildContext context) {
    final base = DuneTokens.of(context).background;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 120 + MediaQuery.paddingOf(context).bottom,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.7],
              colors: [base.withValues(alpha: 0), base],
            ),
          ),
        ),
      ),
    );
  }
}
