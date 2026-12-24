import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_calendar.dart';
import '../../../core/widgets/dune/dune_drag_sheet.dart';
import '../../../core/widgets/dune/dune_grow_confirm.dart';
import '../models/transaction_model.dart';

/// Pilihan dari lembar aksi satu catatan.
sealed class DuneTransactionAction {
  const DuneTransactionAction();
}

final class DuneEditTransaction extends DuneTransactionAction {
  const DuneEditTransaction();
}

final class DuneMoveTransaction extends DuneTransactionAction {
  const DuneMoveTransaction(this.date);

  /// Hari baru; jamnya tetap seperti catatan semula.
  final DateTime date;
}

final class DuneDeleteTransaction extends DuneTransactionAction {
  const DuneDeleteTransaction();
}

/// Lembar satu catatan di Transaksi: Ubah catatan, Pindah tanggal, Hapus
/// catatan. Satu lembar yang berganti langkah dan menyesuaikan tingginya
/// (W09, gerak `tinggi`); konfirmasi hapus tumbuh dari barisnya (`asal`).
Future<DuneTransactionAction?> showDuneTransactionSheet(
  BuildContext context, {
  required TransactionModel transaction,
}) => showDuneDragSheet<DuneTransactionAction>(
  context,
  translucent: true,
  builder: (_) => _TransactionSheet(transaction: transaction),
);

class _TransactionSheet extends StatefulWidget {
  const _TransactionSheet({required this.transaction});

  final TransactionModel transaction;

  @override
  State<_TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<_TransactionSheet> {
  bool _moving = false;
  late DateTime _date = duneDay(widget.transaction.transactionDate.toLocal());

  String get _subtitle {
    final t = widget.transaction;
    final local = t.transactionDate.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${formatIdr(t.amount)}, ${DateLabel.relativeDay(local).toLowerCase()} '
        '${'pukul'.tr} $hh.$mm';
  }

  void _step(bool moving) {
    AppHaptics.sel();
    setState(() => _moving = moving);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final t = widget.transaction;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
      child: _Sized(
        reduce: reduce,
        child: AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          child: _moving
              ? _MoveStep(
                  key: const ValueKey('pindah'),
                  title: 'Pindah tanggal'.tr,
                  subtitle: t.title,
                  date: _date,
                  onDate: (value) => setState(() => _date = value),
                  onCancel: () => _step(false),
                  onConfirm: () => Navigator.of(
                    context,
                  ).pop(DuneMoveTransaction(_date)),
                )
              : _Pad(
                  key: const ValueKey('menu'),
                  child: _MenuStep(
                  key: const ValueKey('menu'),
                  title: t.title,
                  subtitle: _subtitle,
                  onEdit: () =>
                      Navigator.of(context).pop(const DuneEditTransaction()),
                  onMove: () => _step(true),
                  onDelete: (origin) async {
                    final ok = await showDuneGrowConfirm(
                      context,
                      origin: origin,
                      title: 'Hapus catatan ini?'.tr,
                      message: '${t.title} · ${formatIdr(t.amount)}',
                      confirmLabel: 'Hapus'.tr,
                    );
                    if (ok && context.mounted) {
                      Navigator.of(context).pop(const DuneDeleteTransaction());
                    }
                  },
                  onClose: () => Navigator.of(context).pop(),
                  ),
                ),
        ),
      ),
    );
  }
}

class _MenuStep extends StatelessWidget {
  const _MenuStep({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onEdit,
    required this.onMove,
    required this.onDelete,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onEdit;
  final VoidCallback onMove;
  final ValueChanged<Rect> onDelete;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DuneText.title(context, size: 22),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: DuneText.body(
            context,
            size: 16,
            weight: FontWeight.w400,
            color: tokens.textSoft,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),
        _MenuRow(
          icon: DuneIcons.ubah,
          label: 'Ubah catatan'.tr,
          onTap: onEdit,
          first: true,
        ),
        _MenuRow(
          icon: DuneIcons.kalender,
          label: 'Pindah tanggal'.tr,
          onTap: onMove,
        ),
        Builder(
          builder: (rowContext) => _MenuRow(
            icon: DuneIcons.hapus,
            label: 'Hapus catatan'.tr,
            danger: true,
            onTap: () => onDelete(duneRectOf(rowContext)),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.hairline)),
          ),
          child: const SizedBox(height: 14, width: double.infinity),
        ),
        DuneButton(
          label: 'Tutup'.tr,
          kind: DuneButtonKind.ghost,
          onPressed: onClose,
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.first = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = danger ? tokens.danger : tokens.text;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.hairline)),
          ),
          child: SizedBox(
            height: 66,
            child: Row(
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 24),
                Expanded(
                  child: Text(
                    label,
                    style: DuneText.body(
                      context,
                      size: 19,
                      weight: FontWeight.w500,
                      color: color,
                      height: 1.2,
                    ),
                  ),
                ),
                Icon(DuneIcons.kanan, size: 14, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoveStep extends StatelessWidget {
  const _MoveStep({
    super.key,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.onDate,
    required this.onCancel,
    required this.onConfirm,
  });

  final String title;
  final String subtitle;
  final DateTime date;
  final ValueChanged<DateTime> onDate;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final now = DateTime.now();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Pad(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: DuneText.title(context, size: 22)),
              ),
              const SizedBox(height: 4),
              Text(
                '$subtitle · ${DateLabel.day(date)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w500,
                  color: tokens.accent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DuneCalendar(
          initialMonth: date,
          firstDate: DateTime(2000),
          lastDate: duneDay(now),
          start: date,
          onDayTap: onDate,
        ),
        const SizedBox(height: 14),
        _Pad(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: DuneButton(
                  label: 'Batal'.tr,
                  kind: DuneButtonKind.ghost,
                  onPressed: onCancel,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                flex: 8,
                child: DuneButton(
                  label: 'Pindahkan'.tr,
                  onPressed: onConfirm,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tinggi lembar mengikuti isinya dengan gerak; tanpa gerak (animasi
/// dimatikan) langsung berubah, karena AnimatedSize berdurasi nol gagal.
class _Sized extends StatelessWidget {
  const _Sized({required this.reduce, required this.child});

  final bool reduce;
  final Widget child;

  @override
  Widget build(BuildContext context) => reduce
      ? child
      : AnimatedSize(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: child,
        );
}

/// Tepi 20 piksel untuk isi lembar; kalender selebar lembar.
class _Pad extends StatelessWidget {
  const _Pad({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: child,
  );
}
