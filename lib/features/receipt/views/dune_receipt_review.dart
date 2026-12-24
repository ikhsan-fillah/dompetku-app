import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import 'receipt_review_page.dart';

/// Layar Periksa struk di tema Dune (L11): struk kecil miring di kiri, total
/// terbaca di kanan, tiga isian bertanda centang atau "Perlu dicek", daftar
/// barang, lalu Ulangi dan Simpan transaksi. Fungsi dan data sama dengan
/// versi klasik; state dipegang `ReceiptReviewPage` dan diteruskan lewat sini.
class DuneReceiptReview extends StatelessWidget {
  const DuneReceiptReview({
    super.key,
    required this.merchant,
    required this.date,
    required this.total,
    required this.items,
    required this.itemsMatch,
    required this.categoryName,
    required this.categoryChecked,
    required this.totalDoubtful,
    required this.saving,
    required this.onEditMerchant,
    required this.onEditDate,
    required this.onEditTotal,
    required this.onChooseCategory,
    required this.onRetake,
    required this.onSave,
  });

  final String merchant;
  final DateTime date;
  final int total;
  final List<ReceiptLineItem> items;
  final bool itemsMatch;
  final String categoryName;

  /// Kategori yang disarankan sudah dipilih atau dikonfirmasi pengguna.
  final bool categoryChecked;
  final bool totalDoubtful;
  final bool saving;
  final ValueChanged<BuildContext> onEditMerchant;
  final ValueChanged<BuildContext> onEditDate;
  final ValueChanged<BuildContext> onEditTotal;
  final ValueChanged<BuildContext> onChooseCategory;
  final VoidCallback onRetake;
  final VoidCallback onSave;

  /// "Jumat, 18 Des 2026, 19.42".
  String get _dateText {
    final time =
        '${date.hour.toString().padLeft(2, '0')}.'
        '${date.minute.toString().padLeft(2, '0')}';
    final weekday = AppLanguage.weekdayLong(date.weekday);
    return '$weekday, ${DateLabel.day(date)}, $time';
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 36;
    return DunePage(
      scene: const DuneScene.latar(),
      title: 'Periksa struk'.tr,
      child: Stack(
        children: [
          Positioned.fill(
            child: ListView(
              padding: EdgeInsets.only(bottom: 52 + bottom + 16),
              children: [
                _Top(
                  merchant: merchant,
                  total: total,
                  count: itemsMatch ? items.length : 0,
                  doubtful: totalDoubtful && !itemsMatch,
                  onTap: () => onEditTotal(context),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DunePanel(
                    padding: const EdgeInsets.fromLTRB(18, 3, 18, 5),
                    child: Column(
                      children: [
                        _Field(
                          label: 'Toko'.tr,
                          value: merchant.isEmpty ? '-' : merchant,
                          checked: true,
                          onTap: () => onEditMerchant(context),
                        ),
                        const _Rule(),
                        _Field(
                          label: 'Tanggal'.tr,
                          value: _dateText,
                          checked: true,
                          onTap: () => onEditDate(context),
                        ),
                        const _Rule(),
                        _Field(
                          label: 'Kategori'.tr,
                          value: categoryName,
                          checked: categoryChecked,
                          onTap: () => onChooseCategory(context),
                        ),
                      ],
                    ),
                  ),
                ),
                if (itemsMatch) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: SizedBox(
                      height: 45,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Barang'.tr,
                          style: DuneText.body(
                            context,
                            size: 16,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  for (final item in items) _ItemRow(item: item),
                ],
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: bottom,
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  child: DuneButton(
                    label: 'Ulangi'.tr,
                    kind: DuneButtonKind.ghost,
                    onPressed: onRetake,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DuneButton(
                    key: const Key('receipt-confirm'),
                    label: 'Simpan transaksi'.tr,
                    icon: DuneIcons.centang,
                    loading: saving,
                    onPressed: saving ? null : onSave,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Top extends StatelessWidget {
  const _Top({
    required this.merchant,
    required this.total,
    required this.count,
    required this.doubtful,
    required this.onTap,
  });

  final String merchant;
  final int total;
  final int count;
  final bool doubtful;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 156),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 138,
            height: 156,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 25,
                  top: 24,
                  child: Transform.rotate(
                    angle: -4 * math.pi / 180,
                    // Struk adalah gambar kecil: ukuran teksnya tidak ikut
                    // diperbesar.
                    child: MediaQuery.withNoTextScaling(
                      child: _Paper(merchant: merchant, total: total),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 37, right: 16, bottom: 8),
              child: Semantics(
              button: true,
              label: 'Ubah Total'.tr,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total terbaca'.tr,
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w500,
                        color: tokens.textSoft,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Angka bergulir naik ke total saat halaman terbuka.
                    TweenAnimationBuilder<double>(
                      key: ValueKey(total),
                      tween: Tween(begin: 0, end: total.toDouble()),
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => Text(
                        formatIdr(value.round()),
                        maxLines: 1,
                        style: DuneText.amount(context, size: 42),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (count > 0)
                      Text(
                        'Cocok dengan jumlah @count barang'.trParams({
                          'count': '$count',
                        }),
                        key: const Key('receipt-items-match'),
                        style: DuneText.body(
                          context,
                          size: 14,
                          weight: FontWeight.w400,
                          color: tokens.earn,
                          height: 1.55,
                        ),
                      )
                    else if (doubtful)
                      Text(
                        'Perlu dicek'.tr,
                        style: DuneText.body(
                          context,
                          size: 14,
                          weight: FontWeight.w700,
                          color: tokens.isDay ? tokens.accent : tokens.gold,
                          height: 1.55,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Struk kecil: kertas krem miring dengan baris abu dan total. Warna kertas
/// sama di Malam dan Siang (kertas, bukan permukaan tema).
class _Paper extends StatelessWidget {
  const _Paper({required this.merchant, required this.total});

  final String merchant;
  final int total;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF2B2520);
    final text = DuneText.body(
      context,
      size: 8,
      weight: FontWeight.w800,
      color: ink,
      height: 1.2,
    );
    return Container(
      width: 90,
      height: 124,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4EBDC), Color(0xFFE2D5BD)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x45000000),
            blurRadius: 22,
            spreadRadius: -6,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            (merchant.isEmpty ? '-' : merchant).toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.clip,
            textAlign: TextAlign.center,
            style: text,
          ),
          const SizedBox(height: 8),
          for (final (long, short) in const [
            (38.0, 12.0),
            (24.0, 12.0),
            (34.0, 12.0),
            (40.0, 12.0),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  _Bar(width: long),
                  const Spacer(),
                  _Bar(width: short),
                ],
              ),
            ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'TOTAL',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: text,
                ),
              ),
              Flexible(
                child: Text(
                  formatIdrPlain(total),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: text.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 2.5,
    decoration: BoxDecoration(
      color: const Color(0xFF6B635A),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: DuneTokens.of(context).hairline);
}

/// Satu isian: label kecil, nilai, dan tanda centang atau "Perlu dicek".
/// Diketuk untuk diubah.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: checked ? '$label, $value' : '$label, $value, ${'Perlu dicek'.tr}',
      excludeSemantics: true,
      child: DunePress(
        onTap: onTap,
        pressedScale: 0.99,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 73),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: DuneText.body(
                        context,
                        size: 12.5,
                        weight: FontWeight.w400,
                        color: tokens.textMuted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 16,
                        weight: FontWeight.w600,
                        height: 1.55,
                      ),
                    ),
                  ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (checked)
                Icon(DuneIcons.centang, size: 22, color: tokens.earn)
              else
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Perlu dicek'.tr,
                    style: DuneText.body(
                      context,
                      size: 13,
                      weight: FontWeight.w700,
                      color: tokens.isDay ? tokens.accent : tokens.gold,
                      height: 1.5,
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

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final ReceiptLineItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: 38,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            Expanded(
              child: Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  height: 1.55,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              formatIdrPlain(item.amount),
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w400,
                color: tokens.textSoft,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lembar satu isian (toko atau total) dengan tombol Simpan. Mengembalikan
/// teks yang diisi, atau null bila ditutup.
Future<String?> showDuneTextEdit(
  BuildContext context, {
  required String title,
  required String label,
  required String initial,
  bool numeric = false,
}) => showSkinSheet<String>(
  context,
  (_) => _TextEdit(
    title: title,
    label: label,
    initial: initial,
    numeric: numeric,
  ),
  dragHandle: true,
);

class _TextEdit extends StatefulWidget {
  const _TextEdit({
    required this.title,
    required this.label,
    required this.initial,
    required this.numeric,
  });

  final String title;
  final String label;
  final String initial;
  final bool numeric;

  @override
  State<_TextEdit> createState() => _TextEditState();
}

class _TextEditState extends State<_TextEdit> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: DuneText.title(context, size: 22)),
          const SizedBox(height: 16),
          Text(
            widget.label,
            style: DuneText.body(
              context,
              size: 12.5,
              weight: FontWeight.w400,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: widget.numeric
                ? TextInputType.number
                : TextInputType.text,
            onSubmitted: (v) => Navigator.of(context).pop(v),
            style: DuneText.body(context, size: 18, weight: FontWeight.w600),
            cursorColor: tokens.accent,
            decoration: InputDecoration(
              prefixText: widget.numeric ? 'Rp ' : null,
              filled: false,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: tokens.controlRim),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: tokens.accent, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),
          DuneButton(
            label: 'Simpan'.tr,
            onPressed: () => Navigator.of(context).pop(_controller.text),
          ),
        ],
      ),
    );
  }
}
