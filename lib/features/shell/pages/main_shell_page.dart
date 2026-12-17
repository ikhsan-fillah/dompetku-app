import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/fab_hold_hint.dart';
import '../../../core/widgets/fab_hold_menu.dart';
import '../../receipt/services/receipt_image_picker.dart';
import '../../budget/views/budget_page.dart';
import '../../home/pages/home_page.dart';
import '../../profile/pages/profile_page.dart';
import '../../transaction/pages/transaction_list_page.dart';
import '../../transaction/widgets/transaction_form_sheet.dart';
import '../controllers/main_shell_controller.dart';

class MainShellPage extends GetView<MainShellController> {
  const MainShellPage({super.key});

  Widget _tab(int index) => switch (index) {
    0 => const HomePage(),
    1 => const TransactionListPage(),
    2 => const BudgetPage(),
    _ => const ProfilePage(),
  };

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PopScope(
        canPop: controller.tabIndex.value == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          controller.select(0);
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: Obx(() => _tab(controller.tabIndex.value)),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Obx(
                      () => AppBottomNav(
                        currentIndex: controller.tabIndex.value,
                        onSelect: controller.select,
                        onAdd: () => showTransactionSheet(context),
                        fabMenu: [
                          FabMenuItem(
                            label: 'Foto Struk'.tr,
                            icon: LucideIcons.scanLine,
                            onSelected: () => showTransactionSheet(
                              context,
                              autoScan: ReceiptImageSource.camera,
                            ),
                          ),
                          FabMenuItem(
                            label: 'Input Manual'.tr,
                            icon: LucideIcons.pencil,
                            onSelected: () => showTransactionSheet(context),
                          ),
                        ],
                        fabHint: FabHoldHint(
                          enabled: controller.tabIndex.value == 0,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
