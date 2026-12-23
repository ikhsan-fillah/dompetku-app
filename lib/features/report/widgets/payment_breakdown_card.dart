import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constant/payment_provider.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/app_progress_bar.dart';
import '../services/payment_breakdown_service.dart';

/// Pengeluaran bulan ini per metode pembayaran: nominal, bagian dari total,
/// dan aplikasi atau bank terbesar di tiap metode.
class PaymentBreakdownList extends StatelessWidget {
  const PaymentBreakdownList({
    super.key,
    required this.groups,
    required this.total,
    required this.money,
  });

  final List<PaymentGroup> groups;
  final int total;
  final String Function(int) money;

  /// Kartu berguna bila setidaknya satu pengeluaran menyebut metodenya.
  static bool worthShowing(List<PaymentGroup> groups) =>
      groups.any((g) => g.method != null);

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final barColor = skin.isDune ? skin.accent : skin.ink;
    return Column(
      children: [
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _Row(
            group: groups[i],
            share: total <= 0 ? 0.0 : groups[i].total / total,
            money: money,
            barColor: barColor,
          ),
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.group,
    required this.share,
    required this.money,
    required this.barColor,
  });

  final PaymentGroup group;
  final double share;
  final String Function(int) money;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final named = [
      for (final p in group.providers)
        if (p.provider != null) p,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                paymentLabel(group.method, null).tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: skin.body(context, size: 12, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              money(group.total),
              style: skin.mono(
                context,
                size: 12,
                weight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        AppProgressBar(value: share, color: barColor, trackColor: skin.track),
        const SizedBox(height: 5),
        Text(
          '@count transaksi · @percent%'.trParams({
            'count': '${group.count}',
            'percent': '${(share * 100).round()}',
          }),
          style: skin.body(context, size: 10.5, color: skin.mut),
        ),
        if (named.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            [
              for (final p in named.take(3))
                '${PaymentProvider.label(p.provider!)} ${money(p.total)}',
            ].join(' · '),
            style: skin.body(context, size: 10.5, color: skin.ink2),
          ),
        ],
      ],
    );
  }
}
