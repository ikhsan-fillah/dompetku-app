import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/skin.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/widgets/skin_card.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_bar_icon_button.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../controllers/recurring_controller.dart';
import '../models/recurring_rule.dart';
import '../services/recurring_next.dart';
import '../services/recurring_totals.dart';
import 'dune_recurring_view.dart';
import 'recurring_add_sheet.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/swipe_actions.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/app_switch.dart';

/// Daftar recurring: item aktif/nonaktif lewat sakelar. Nonaktif tidak dihapus.
class RecurringPage extends StatefulWidget {
  const RecurringPage({super.key});

  @override
  State<RecurringPage> createState() => _RecurringPageState();
}

class _RecurringPageState extends State<RecurringPage> {
  @override
  void initState() {
    super.initState();
    // Dari menu tombol tambah: langsung buka lembar tambah.
    final args = Get.arguments;
    if (args is Map && args['openAdd'] == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final saved = await showRecurringAddSheet(context);
        if (saved && mounted) await Get.find<RecurringController>().load();
      });
    }
  }

  Future<void> _add(RecurringController controller) async {
    final saved = await showRecurringAddSheet(context);
    if (saved) await controller.load();
  }

  Future<void> _editRule(
    RecurringController controller,
    RecurringRule rule,
  ) async {
    final saved = await showRecurringAddSheet(context, edit: rule);
    if (saved) await controller.load();
  }

  Future<void> _deleteRule(
    RecurringController controller,
    RecurringRule rule,
  ) async {
    final ok = await controller.remove(rule.id!);
    if (!ok) return;
    AppToast.show(
      title: 'Transaksi berulang dihapus'.tr,
      message: rule.name,
      kind: ToastKind.undo,
      actionLabel: 'Urungkan'.tr,
      onAction: () => controller.restoreRule(rule),
      duration: const Duration(seconds: 4),
    );
  }

  Widget _body(BuildContext context, RecurringController controller) {
    final skin = Skin.of(context);
    return Obx(() {
      final state = controller.state.value;
      switch (state.status) {
        case ResourceStatus.idle:
        case ResourceStatus.loading:
          return const Center(child: CircularProgressIndicator());
        case ResourceStatus.error:
          return Center(
            child: Text(
              state.message ?? 'Gagal memuat transaksi berulang.'.tr,
              style: skin.body(context, color: skin.spend),
            ),
          );
        case ResourceStatus.empty:
          final text =
              'Belum ada transaksi berulang. Tambahkan sewa, langganan, atau tagihan.'
                  .tr;
          if (skin.isDune) {
            return Center(
              child: DuneMessage(
                icon: DuneIcons.berulang,
                title: text,
                action: DuneButton(
                  label: 'Tambah transaksi berulang'.tr,
                  icon: DuneIcons.tambah,
                  onPressed: () => _add(controller),
                ),
              ),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: skin.body(context, size: 13, color: skin.mut),
              ),
            ),
          );
        case ResourceStatus.success:
          final rules = state.data ?? const <RecurringRule>[];
          final next = RecurringNext.bill(rules, controller.now());
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
            children: [
              _TotalsRow(rules: rules),
              if (next != null) ...[
                const SizedBox(height: 10),
                _NextBillCard(bill: next),
              ],
              const SizedBox(height: 12),
              for (final rule in rules)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DismissibleRule(rule: rule, controller: controller),
                ),
            ],
          );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RecurringController>();
    // "Recurring transactions" terlalu panjang untuk satu baris.
    final title = AppLanguage.isEnglish ? 'Recurring' : 'Transaksi berulang'.tr;
    return AppearanceBuilder(
      builder: (context, appearance) => appearance.isDune
          ? DuneScope(
              isDay: appearance == Appearance.duneDay,
              child: DuneRecurringView(
                controller: controller,
                title: 'Berulang'.tr,
                onAdd: () => _add(controller),
                onEdit: (rule) => _editRule(controller, rule),
                onDelete: (rule) => _deleteRule(controller, rule),
              ),
            )
          : Scaffold(
              backgroundColor: AppColors.paper,
              body: SafeArea(
                child: Column(
                  children: [
                    AppTitleBar(
                      title: title,
                      action: AppBarIconButton(
                        tooltip: 'Tambah transaksi berulang'.tr,
                        icon: LucideIcons.plus,
                        onPressed: () => _add(controller),
                      ),
                    ),
                    Expanded(child: _body(context, controller)),
                  ],
                ),
              ),
            ),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  const _TotalsRow({required this.rules});

  final List<RecurringRule> rules;

  @override
  Widget build(BuildContext context) {
    final totals = RecurringTotals.monthly(rules);
    return Row(
      children: [
        Expanded(
          child: _TotalCard(
            label: 'Keluar per bulan'.tr,
            value: totals.out,
            color: Skin.of(context).spend,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TotalCard(
            label: 'Masuk per bulan'.tr,
            value: totals.income,
            color: Skin.of(context).earn,
          ),
        ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return SkinCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: skin.body(context, size: 12, color: skin.mut)),
          const SizedBox(height: 6),
          RollingText(
            formatIdr(value),
            style: skin.mono(
              context,
              size: 15,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tagihan keluar terdekat: nama, jumlah, dan berapa hari lagi.
class _NextBillCard extends StatelessWidget {
  const _NextBillCard({required this.bill});

  final NextBill bill;

  String _when() {
    final date =
        '${bill.date.day} ${AppLanguage.monthShort(bill.date.month)} ${bill.date.year}';
    final days = switch (bill.days) {
      0 => 'Hari ini'.tr,
      1 => 'Besok'.tr,
      final n => '@days hari lagi'.trParams({'days': '$n'}),
    };
    return '$days · $date';
  }

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return SkinCard(
      padding: const EdgeInsets.all(14),
      child: Semantics(
        container: true,
        label:
            '${'Tagihan berikutnya'.tr}: ${bill.rule.name}, ${formatIdr(bill.rule.amount)}, ${_when()}',
        excludeSemantics: true,
        child: Column(
          key: const Key('next-bill'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tagihan berikutnya'.tr,
              style: skin.body(context, size: 12, color: skin.mut),
            ),
            const SizedBox(height: 6),
            Text(
              bill.rule.name,
              style: skin.body(context, size: 15, weight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              formatIdr(bill.rule.amount),
              style: skin.mono(
                context,
                size: 15,
                weight: FontWeight.w700,
                color: skin.spend,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _when(),
              key: const Key('next-bill-when'),
              style: skin.body(
                context,
                size: 12,
                weight: FontWeight.w600,
                color: bill.days <= 1 ? skin.accent : skin.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu aturan: ketuk untuk Edit, geser ke kiri untuk Edit dan Hapus.
/// Hapus bisa diurungkan.
class _DismissibleRule extends StatelessWidget {
  const _DismissibleRule({required this.rule, required this.controller});

  final RecurringRule rule;
  final RecurringController controller;

  Future<void> _edit(BuildContext context) async {
    final saved = await showRecurringAddSheet(context, edit: rule);
    if (saved) await controller.load();
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await controller.remove(rule.id!);
    if (!ok) return;
    AppToast.show(
      title: 'Transaksi berulang dihapus'.tr,
      message: rule.name,
      kind: ToastKind.undo,
      actionLabel: 'Urungkan'.tr,
      onAction: () => controller.restoreRule(rule),
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SwipeActions(
      key: ValueKey('rule-${rule.id}'),
      groupTag: 'recurring',
      radius: 12,
      onEdit: () => _edit(context),
      onDelete: () => _delete(context),
      child: _RuleTile(
        rule: rule,
        onTap: () => _edit(context),
        onToggle: (value) => controller.setActive(rule.id!, value),
      ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.rule,
    required this.onTap,
    required this.onToggle,
  });

  final RecurringRule rule;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  bool get _isIncome => rule.type == RecurringType.income;

  static const _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// Jadwal berulang, bukan batas waktu: "tiap tanggal 5", "tiap Senin".
  String get _schedule => switch (rule.frequency) {
    RecurringFrequency.monthly => 'Bulanan · tiap tanggal @day'.trParams({
      'day': _dayLabel(rule.dayOfMonth ?? rule.startDate.day),
    }),
    RecurringFrequency.weekly => 'Mingguan · tiap @weekday'.trParams({
      'weekday': _weekdays[(rule.weekday ?? rule.startDate.weekday) - 1].tr,
    }),
    RecurringFrequency.yearly => 'Tahunan · tiap @date'.trParams({
      'date':
          '${rule.startDate.day} ${AppLanguage.monthShort(rule.startDate.month)}',
    }),
  };

  /// Bahasa Inggris memakai akhiran urutan (5th); Indonesia cukup angka.
  static String _dayLabel(int day) =>
      AppLanguage.isEnglish ? _ordinal(day) : '$day';

  static String _ordinal(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    return switch (day % 10) {
      1 => '${day}st',
      2 => '${day}nd',
      3 => '${day}rd',
      _ => '${day}th',
    };
  }

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final amountText = _isIncome
        ? '+ ${formatIdr(rule.amount)}'
        : '- ${formatIdr(rule.amount)}';
    final boxColor = skin.isDune
        ? (_isIncome ? skin.earnSoft : skin.accentSoft)
        : (_isIncome ? AppColors.earn : AppColors.catBills);
    final iconColor = skin.isDune
        ? (_isIncome ? skin.earn : skin.accent)
        : AppColors.card;
    return SkinCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  skin.isDune
                      ? DuneIcons.berulang
                      : (_isIncome
                            ? LucideIcons.wallet
                            : LucideIcons.receiptText),
                  size: 18,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.name,
                      style: skin.body(
                        context,
                        size: 14,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$amountText · $_schedule',
                      style: skin.mono(context, size: 11, color: skin.mut),
                    ),
                  ],
                ),
              ),
              AppSwitch(value: rule.isActive, onChanged: onToggle),
            ],
          ),
        ),
      ),
    );
  }
}
