import 'package:flutter/material.dart';
import 'package:dompetku_app/core/widgets/dune/dune_refresh.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../models/budget_view_model.dart';

/// Daftar anggaran terarsip bergaya Dune (L18): jam pasir kecil yang
/// menunjukkan sisa akhir, nama, terpakai dari batas, Pulihkan dan Hapus.
class DuneBudgetArchiveList extends StatelessWidget {
  const DuneBudgetArchiveList({
    super.key,
    required this.items,
    required this.onRestore,
    required this.onDelete,
    required this.onRefresh,
  });

  final List<BudgetViewModel> items;
  final ValueChanged<BudgetViewModel> onRestore;
  final ValueChanged<BudgetViewModel> onDelete;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DuneRefresh(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: DuneRefresh.physics,
        padding: const EdgeInsets.fromLTRB(24, 9, 24, 32),
        itemCount: items.length,
        separatorBuilder: (_, _) => Container(height: 1, color: tokens.hairline),
        itemBuilder: (context, index) => _ArchivedRow(
          item: items[index],
          onRestore: () => onRestore(items[index]),
          onDelete: () => onDelete(items[index]),
        ),
      ),
    );
  }
}

class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({
    required this.item,
    required this.onRestore,
    required this.onDelete,
  });

  final BudgetViewModel item;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final limit = item.budget.amountLimit;
    final remainingShare = limit <= 0
        ? 0.0
        : (item.remaining / limit).clamp(0.0, 1.0);
    final exceeded = item.used > limit;
    final summary = (item.isOverall
            ? '@used dari @limit, keseluruhan'
            : '@used dari @limit')
        .trParams({
          'used': formatIdr(item.used),
          'limit': formatIdr(limit),
        });
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hanya gambar: isinya sudah tertulis di teks di sebelahnya.
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(left: 0, top: 2),
              child: Image.asset(
                DuneArt.hourglass(remainingShare),
                key: const ValueKey('archive-hourglass'),
                width: 62,
                height: 104,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.budget.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(
                    context,
                    size: 16.5,
                    weight: FontWeight.w700,
                    color: tokens.text,
                    height: 1.6,
                  ),
                ),
                Text(
                  summary,
                  style: DuneText.body(
                    context,
                    size: 14,
                    weight: FontWeight.w400,
                    color: exceeded ? tokens.danger : tokens.textMuted,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Flexible(
                      child: _RestorePill(
                        onTap: onRestore,
                        name: item.budget.name,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Semantics(
                      button: true,
                      label: '@action @name'.trParams({
                        'action': 'Hapus'.tr,
                        'name': item.budget.name,
                      }),
                      excludeSemantics: true,
                      child: DunePress(
                        onTap: () {
                          AppHaptics.tick();
                          onDelete();
                        },
                        child: SizedBox.square(
                          dimension: 44,
                          child: Icon(
                            DuneIcons.hapus,
                            size: 22,
                            color: tokens.danger,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RestorePill extends StatelessWidget {
  const _RestorePill({required this.onTap, required this.name});

  final VoidCallback onTap;
  final String name;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: '@action @name'.trParams({'action': 'Pulihkan'.tr, 'name': name}),
      excludeSemantics: true,
      child: DunePress(
        onTap: () {
          AppHaptics.tick();
          onTap();
        },
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: tokens.isDay
                ? const Color(0x59FFFFFF)
                : const Color(0x1AFFE2BA),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: tokens.text.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(DuneIcons.pulihkan, size: 20, color: tokens.text),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Pulihkan'.tr,
                    style: DuneText.body(
                      context,
                      size: 14,
                      weight: FontWeight.w600,
                      color: tokens.text,
                      height: 1.4,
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
