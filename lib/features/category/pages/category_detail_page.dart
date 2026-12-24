import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/constant/domain_enums.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/duotone_icon.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/category_icon_box.dart';
import '../../../core/widgets/sort_chip.dart';
import '../../transaction/models/transaction_model.dart';
import '../../transaction/widgets/transaction_form_sheet.dart';
import '../controllers/category_detail_controller.dart';
import '../services/category_detail_service.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/swipe_actions.dart';

class CategoryDetailPage extends StatefulWidget {
  const CategoryDetailPage({super.key});

  @override
  State<CategoryDetailPage> createState() => _CategoryDetailPageState();
}

class _CategoryDetailPageState extends State<CategoryDetailPage> {
  final controller = Get.find<CategoryDetailController>();
  final scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent - 300) {
        controller.loadNextPage();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  String _dateLabel(DateTime date) => DateLabel.day(date);

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: Builder(builder: _duneBody),
          )
        : _classicBody(context),
  );

  Widget _duneBody(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Obx(() {
      final category = controller.category.value;
      final current = controller.state.value;
      final sortNewest =
          controller.sort.value == CategoryTransactionSort.newest;
      return DunePage(
        scene: DuneScene.kategoriDetail,
        title: category?.displayName ?? 'Detail kategori'.tr,
        action: DuneChip(
          label: sortNewest ? 'Terbaru'.tr : 'Terlama'.tr,
          icon: DuneIcons.filter,
          onTap: () => controller.setSort(
            sortNewest
                ? CategoryTransactionSort.oldest
                : CategoryTransactionSort.newest,
          ),
        ),
        child: switch (current.status) {
          ResourceStatus.idle || ResourceStatus.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          ResourceStatus.error => Center(
            child: DuneMessage(
              icon: DuneIcons.peringatan,
              title: current.message ?? 'Gagal memuat transaksi kategori.'.tr,
              action: DuneButton(
                label: 'Coba lagi'.tr,
                onPressed: controller.load,
              ),
            ),
          ),
          ResourceStatus.empty => Center(
            child: DuneMessage(
              icon: DuneIcons.transaksi,
              title: 'Belum ada transaksi pada kategori ini'.tr,
              message: 'Transaksi dengan kategori ini akan tampil di sini.'.tr,
            ),
          ),
          ResourceStatus.success => _duneContent(context, tokens),
        },
      );
    });
  }

  Widget _duneContent(BuildContext context, DuneTokens tokens) {
    final category = controller.category.value;
    final summary = controller.summary.value;
    final groups = controller.groups;
    final color = CategoryStyle.color(category?.colorValue ?? 0xFF90A4AE);
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      itemCount: groups.length + 1 + (controller.isLoadingMore.value ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: DunePanel(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.15),
                    ),
                    child: DuotoneIconView(
                      CategoryStyle.duotone(category?.iconKey ?? 'more_horiz'),
                      color: color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatIdr(summary?.total ?? 0),
                            style: DuneText.amount(context, size: 26),
                          ),
                        ),
                        Text(
                          '@count transaksi'.trParams({
                            'count': '${summary?.count ?? 0}',
                          }),
                          style: DuneText.body(
                            context,
                            size: 12.5,
                            color: tokens.textMuted,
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
        if (index == groups.length + 1) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final group = groups[index - 1];
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                child: Text(
                  _dateLabel(group.date),
                  style: DuneText.body(
                    context,
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: tokens.textSoft,
                  ),
                ),
              ),
              DunePanel(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                radius: 22,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Column(
                    children: [
                      for (final (i, t) in group.transactions.indexed)
                        SwipeActions(
                          key: ValueKey('category-tx-${t.id}'),
                          groupTag: 'category-transactions',
                          radius: 0,
                          onEdit: () => showTransactionSheet(context, edit: t),
                          child: DuneRow(
                            first: i == 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            onTap: () => showTransactionSheet(context, edit: t),
                            title: t.title,
                            subtitle: _timeAndSource(t),
                            trailing: DuneRowAmount(
                              formatIdr(t.amount),
                              isIncome: t.type == TransactionType.income,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _timeAndSource(TransactionModel t) {
    final at = t.transactionDate.toLocal();
    return [
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}',
      if (t.merchantOrSource?.isNotEmpty == true) t.merchantOrSource!,
    ].join(' · ');
  }

  Widget _classicBody(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTitleBar(
              titleWidget: Obx(
                () => Text(
                  controller.category.value?.displayName ??
                      'Detail kategori'.tr,
                  // Nama panjang dipotong "…" di satu baris, ukuran tetap.
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(size: 26),
                ),
              ),
              // Chip urutan yang sama dengan Transaksi dan Anggaran.
              action: Obx(
                () => SortChip<CategoryTransactionSort>(
                  value: controller.sort.value,
                  options: CategoryTransactionSort.values,
                  chipLabel: (sort) => switch (sort) {
                    CategoryTransactionSort.newest => 'Terbaru'.tr,
                    CategoryTransactionSort.oldest => 'Terlama'.tr,
                  },
                  menuLabel: (sort) => switch (sort) {
                    CategoryTransactionSort.newest => 'Tanggal terbaru'.tr,
                    CategoryTransactionSort.oldest => 'Tanggal terlama'.tr,
                  },
                  onSelected: controller.setSort,
                  tooltip: 'Urutkan transaksi'.tr,
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                final current = controller.state.value;
                return switch (current.status) {
                  ResourceStatus.idle ||
                  ResourceStatus.loading => const ListSkeleton(),
                  ResourceStatus.error => AppErrorView(
                    message:
                        current.message ??
                        'Gagal memuat transaksi kategori.'.tr,
                    onRetry: controller.load,
                  ),
                  ResourceStatus.empty => AppEmptyView(
                    icon: LucideIcons.receipt,
                    title: 'Belum ada transaksi pada kategori ini'.tr,
                    message:
                        'Transaksi dengan kategori ini akan tampil di sini.'.tr,
                  ),
                  ResourceStatus.success => _content(context),
                };
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final category = controller.category.value;
    final summary = controller.summary.value;
    final groups = controller.groups;
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        12,
        AppSpacing.page,
        120,
      ),
      // Indikator di bawah hanya saat halaman berikutnya sedang dimuat;
      // sebelumnya selalu ada, jadi layar tampak memuat terus.
      itemCount: groups.length + 1 + (controller.isLoadingMore.value ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return AppCard(
            child: Row(
              children: [
                CategoryIconBox.category(
                  iconKey: category?.iconKey ?? 'more_horiz',
                  color: CategoryStyle.color(
                    category?.colorValue ?? 0xFF90A4AE,
                  ),
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category?.displayName ?? 'Detail kategori'.tr,
                        style: AppText.body(size: 14, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      RollingText(
                        '@total · @count transaksi'.trParams({
                          'total': formatIdr(summary?.total ?? 0),
                          'count': '${summary?.count ?? 0}',
                        }),
                        style: AppText.mono(
                          size: 11.5,
                          weight: FontWeight.w500,
                          color: AppColors.mut,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        if (index == groups.length + 1) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final group = groups[index - 1];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 7, left: 2),
              child: Text(
                _dateLabel(group.date),
                style: AppText.monoLabel(color: AppColors.mut),
              ),
            ),
            for (final transaction in group.transactions)
              _TransactionRow(transaction: transaction),
          ],
        );
      },
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type.name == 'income';
    // Kartu rapat: tinggi sama dengan kartu di halaman Transaksi. Geser ke
    // kiri hanya memunculkan Edit; hapus dilakukan dari halaman Transaksi.
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SwipeActions(
        key: ValueKey('category-tx-${transaction.id}'),
        groupTag: 'category-transactions',
        onEdit: () => showTransactionSheet(context, edit: transaction),
        child: AppCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.smallButton),
            onTap: () => showTransactionSheet(context, edit: transaction),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 13,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            '${transaction.transactionDate.toLocal().hour.toString().padLeft(2, '0')}:${transaction.transactionDate.toLocal().minute.toString().padLeft(2, '0')}',
                            if (transaction.merchantOrSource?.isNotEmpty ==
                                true)
                              transaction.merchantOrSource!,
                            if (transaction.paymentMethod != null)
                              transaction.paymentMethod!.name,
                          ].join(' · '),
                          style: AppText.body(size: 10.5, color: AppColors.mut),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 132),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${isIncome ? '+' : '-'}${formatIdr(transaction.amount)}',
                        style: AppText.mono(
                          size: 12.5,
                          weight: FontWeight.w500,
                          color: isIncome ? AppColors.earn : AppColors.spend,
                        ),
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
