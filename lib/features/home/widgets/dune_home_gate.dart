import 'package:flutter/material.dart';
import '../../../core/widgets/dune/dune_sheen.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_mark.dart';
import '../../../core/widgets/dune/dune_motion.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/privacy_amount.dart';
import '../../dashboard/models/dashboard_summary_model.dart';

/// Gerbang Beranda: mulut cacing pasir di balik kartu saldo dari kaca.
class DuneHomeGate extends StatelessWidget {
  const DuneHomeGate({
    super.key,
    required this.summary,
    this.range,
    this.onPickPeriod,
  });

  /// Null selama data dimuat.
  final DashboardSummaryModel? summary;

  /// Periode yang sedang dilihat; menentukan label "Saldo Desember".
  final DateRange? range;

  /// Ketuk label saldo membuka pilihan periode.
  final VoidCallback? onPickPeriod;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        // Ukuran kanvas: gerbang 358 x 396.
        final s = box.maxWidth / 358;
        return ClipRRect(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(179 * s),
            bottom: const Radius.circular(32),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: 396 * s),
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  left: -8 * s,
                  top: -34 * s,
                  width: 373 * s,
                  height: 560 * s,
                  child: DuneDrift(
                    loop: false,
                    alignment: const Alignment(0.02, -0.37),
                    child: DuneImage(DuneArt.wormGiant, isDay: tokens.isDay),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.4, 1],
                        colors: tokens.isDay
                            ? const [Color(0x1FF3DDB8), Color(0x80E9D4B4)]
                            : const [Color(0x00120C09), Color(0x6B180D07)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 115 * s,
                  child: DuneMark(width: 164 * s),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(12, 178 * s, 12, 12),
                  child: DuneGlass(
                    onImage: true,
                    padding: EdgeInsets.zero,
                    child: Stack(
                      children: [
                        // Kilap berjalan di bawah teks.
                        const Positioned.fill(child: DuneSheen()),
                        RepaintBoundary(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: _Balance(
                              summary: summary,
                              range: range,
                              onPickPeriod: onPickPeriod,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.summary, this.range, this.onPickPeriod});

  final DashboardSummaryModel? summary;
  final DateRange? range;
  final VoidCallback? onPickPeriod;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final data = summary;
    final month = range == null ? null : DateLabel.monthOf(range!);
    if (data == null) {
      return Semantics(
        label: 'Memuat'.tr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (width, height) in const [
              (110.0, 14.0),
              (230.0, 38.0),
              (170.0, 14.0),
              (280.0, 40.0),
            ])
              Container(
                width: width,
                height: height,
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: tokens.text.withValues(alpha: 0.1),
                ),
              ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  button: onPickPeriod != null,
                  child: GestureDetector(
                    key: const ValueKey('balance-period'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onPickPeriod,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 1,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              month == null
                                  ? 'Saldo periode ini'.tr
                                  : 'Saldo @month'.trParams({
                                      'month': AppLanguage.monthLong(month),
                                    }),
                              style: DuneText.body(
                                context,
                                size: 13,
                                weight: FontWeight.w600,
                                color: tokens.textSoft,
                              ),
                            ),
                            // Tanggal dari dan sampai, sama seperti di Tally
                            // klasik; ketuk untuk mengganti periode.
                            if (range case final shown?)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      DateLabel.range(shown),
                                      key: const ValueKey('balance-range'),
                                      style: DuneText.body(
                                        context,
                                        size: 13,
                                        weight: FontWeight.w700,
                                        color: tokens.accent,
                                      ),
                                    ),
                                  ),
                                  if (onPickPeriod != null) ...[
                                    const SizedBox(width: 4),
                                    RotatedBox(
                                      quarterTurns: 1,
                                      child: Icon(
                                        DuneIcons.kanan,
                                        size: 14,
                                        color: tokens.accent,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            BalanceEyeButton(color: tokens.textSoft),
          ],
        ),
        PrivacyBuilder(
          builder: (context, hidden) {
            final style = DuneText.amount(
              context,
              size: 41,
            ).copyWith(fontWeight: FontWeight.w700);
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: hidden
                  ? HiddenAmountText(style: style)
                  : AnimatedAmount(
                      value: data.balance,
                      format: formatIdr,
                      style: style,
                    ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          data.balance < 0
              ? 'Lebih banyak air yang keluar'.tr
              : month != null
              ? 'Air tersimpan bulan ini'.tr
              : 'Air yang masih tersimpan'.tr,
          style: DuneText.tale(context, size: 16),
        ),
        Container(
          margin: const EdgeInsets.only(top: 13),
          padding: const EdgeInsets.only(top: 13),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: tokens.text.withValues(alpha: 0.14)),
            ),
          ),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: _Flow(
                  icon: DuneIcons.masuk,
                  label: 'Pemasukan'.tr,
                  amount: data.income,
                  color: tokens.isDay ? tokens.earn : const Color(0xFF7CC8F4),
                ),
              ),
              Expanded(
                child: _Flow(
                  icon: DuneIcons.keluar,
                  label: 'Pengeluaran'.tr,
                  amount: data.expense,
                  color: tokens.isDay ? tokens.danger : const Color(0xFFF79A78),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Flow extends StatelessWidget {
  const _Flow({
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: [
        DuneIconDisc(icon: icon, color: color, size: 34),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.body(
                  context,
                  size: 12,
                  height: 1.3,
                  color: DuneTokens.of(context).textSoft,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: PrivacyBuilder(
                  builder: (context, hidden) {
                    final style =
                        DuneText.amount(
                          context,
                          size: 14,
                          color: color,
                        ).copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                          height: 1.3,
                        );
                    return hidden
                        ? HiddenAmountText(style: style)
                        : AnimatedAmount(
                            value: amount,
                            format: formatIdr,
                            style: style,
                          );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
