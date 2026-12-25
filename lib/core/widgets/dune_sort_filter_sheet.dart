import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../i18n/app_language.dart';
import '../theme/dune/dune_category.dart';
import '../theme/dune/dune_icons.dart';
import '../theme/dune/dune_theme.dart';
import '../theme/dune/dune_tokens.dart';
import '../utils/date_label.dart';
import '../utils/formatter.dart';
import '../utils/haptics.dart';
import 'app_date_picker.dart';
import 'dune/dune_button.dart';
import 'dune/dune_drag_sheet.dart';
import 'dune/dune_press.dart';
import 'dune/dune_ring_chip.dart';
import 'dune/dune_scene.dart';
import 'sort_filter_sheet.dart';

/// Urutkan dan saring bertema Dune (L13). Isi dan hasilnya sama dengan
/// [showSortFilterSheet] klasik; yang beda hanya rupa dan geraknya.
Future<SortFilterValue<T>?> showDuneSortFilterSheet<T>(
  BuildContext context, {
  required SortFilterValue<T> value,
  required T defaultSort,
  required List<T> sortOptions,
  required String Function(T) sortLabel,
  required List<FilterCategory> categories,
  List<FilterPayment> payments = const [],
  required bool showAmount,
  required bool showDate,
  required Future<int?> Function(SortFilterValue<T> value)? countFor,
}) => showDuneDragSheet<SortFilterValue<T>>(
  context,
  scene: DuneScene.lembarSenja,
  startY: 74,
  builder: (_) => _DuneSortFilter<T>(
    initial: value,
    defaultSort: defaultSort,
    sortOptions: sortOptions,
    sortLabel: sortLabel,
    categories: categories,
    payments: payments,
    showAmount: showAmount,
    showDate: showDate,
    countFor: countFor,
  ),
);

class _DuneSortFilter<T> extends StatefulWidget {
  const _DuneSortFilter({
    required this.initial,
    required this.defaultSort,
    required this.sortOptions,
    required this.sortLabel,
    required this.categories,
    required this.payments,
    required this.showAmount,
    required this.showDate,
    required this.countFor,
  });

  final SortFilterValue<T> initial;
  final T defaultSort;
  final List<T> sortOptions;
  final String Function(T) sortLabel;
  final List<FilterCategory> categories;
  final List<FilterPayment> payments;
  final bool showAmount;
  final bool showDate;
  final Future<int?> Function(SortFilterValue<T> value)? countFor;

  @override
  State<_DuneSortFilter<T>> createState() => _DuneSortFilterState<T>();
}

class _DuneSortFilterState<T> extends State<_DuneSortFilter<T>> {
  late T _sort = widget.initial.sort;
  late final Set<int> _ids = {...widget.initial.categoryIds};
  late DateTimeRange? _range = widget.initial.range;
  late String? _payment = widget.initial.paymentKey;
  late final _min = TextEditingController(
    text: widget.initial.minAmount == null
        ? ''
        : formatIdrPlain(widget.initial.minAmount!),
  );
  late final _max = TextEditingController(
    text: widget.initial.maxAmount == null
        ? ''
        : formatIdrPlain(widget.initial.maxAmount!),
  );
  int? _count;
  Timer? _debounce;

  SortFilterValue<T> get _value => SortFilterValue<T>(
    sort: _sort,
    categoryIds: {..._ids},
    minAmount: _amount(_min),
    maxAmount: _amount(_max),
    range: _range,
    paymentKey: _payment,
  );

  static int? _amount(TextEditingController c) {
    final digits = c.text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : int.parse(digits);
  }

  bool get _invalid {
    final min = _amount(_min);
    final max = _amount(_max);
    return min != null && max != null && min > max;
  }

  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _changed(VoidCallback change) {
    setState(change);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _refreshCount);
  }

  Future<void> _refreshCount() async {
    final count = widget.countFor;
    if (count == null || _invalid) return;
    final result = await count(_value);
    if (mounted) setState(() => _count = result);
  }

  void _reset() {
    AppHaptics.tick();
    _changed(() {
      _sort = widget.defaultSort;
      _ids.clear();
      _range = null;
      _payment = null;
      _min.clear();
      _max.clear();
    });
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showAppDateRangePicker(
      context,
      initialRange: _range ?? DateTimeRange(start: today, end: today),
      firstDate: DateTime(2000),
      lastDate: today,
      title: 'Tanggal'.tr,
    );
    if (picked != null) _changed(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final expense = [
      for (final c in widget.categories)
        if (!c.isIncome) c,
    ];
    final income = [
      for (final c in widget.categories)
        if (c.isIncome) c,
    ];
    final label = DuneText.body(
      context,
      size: 13.5,
      weight: FontWeight.w700,
      color: tokens.textSoft,
      height: 1.5,
    );
    final sub = DuneText.body(
      context,
      size: 13,
      weight: FontWeight.w400,
      color: tokens.textMuted,
      height: 1.5,
    );
    final ctaLabel = _count == null || _invalid
        ? 'Terapkan'.tr
        : 'Tampilkan @count hasil'.trParams({'count': '$_count'});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 3, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Urutkan dan saring'.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.title(context, size: 22),
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        child: DunePress(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _reset,
                            child: SizedBox(
                              width: 50,
                              height: 44,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Reset'.tr,
                                  style: DuneText.body(
                                    context,
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: tokens.accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text('Urutkan'.tr, style: label),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [
                      for (final option in widget.sortOptions)
                        Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: DuneRingChip(
                            label: widget.sortLabel(option),
                            selected: option == _sort,
                            onTap: () => _changed(() => _sort = option),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.categories.isNotEmpty) ...[
                  const SizedBox(height: 15),
                  Text('Kategori'.tr, style: label),
                  for (final (title, group) in [
                    ('Pengeluaran'.tr, expense),
                    ('Pemasukan'.tr, income),
                  ])
                    if (group.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 9, bottom: 13),
                        child: Text(title, style: sub),
                      ),
                      for (var i = 0; i < group.length; i += 5)
                        SizedBox(
                          height: 78,
                          child: OverflowBox(
                            alignment: Alignment.centerLeft,
                            minWidth: 370,
                            maxWidth: 370,
                            child: Transform.translate(
                              offset: const Offset(-8, 0),
                              child: Row(
                                children: [
                                  for (final category in group.skip(i).take(5))
                                    _CategoryTile(
                                      category: category,
                                      selected: _ids.contains(category.id),
                                      onTap: () => _changed(() {
                                        if (!_ids.remove(category.id)) {
                                          _ids.add(category.id);
                                        }
                                      }),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                    ],
                ],
                if (widget.payments.isNotEmpty) ...[
                  const SizedBox(height: 19),
                  Text('Metode pembayaran'.tr, style: label),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      children: [
                        for (final (key, name) in [
                          (null, 'Semua'.tr),
                          for (final p in widget.payments) (p.key, p.label),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 3),
                            child: DuneRingChip(
                              key: ValueKey('filter-payment-${key ?? 'all'}'),
                              label: name,
                              selected: _payment == key,
                              onTap: () => _changed(() => _payment = key),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (widget.showAmount) ...[
                  const SizedBox(height: 19),
                  Text('Nominal'.tr, style: label),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _AmountBox(
                          key: const Key('filter-min'),
                          controller: _min,
                          label: 'Minimal'.tr,
                          emptyLabel: 'Minimal'.tr,
                          invalid: _invalid,
                          onChanged: () => _changed(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _AmountBox(
                          key: const Key('filter-max'),
                          controller: _max,
                          label: 'Maksimal'.tr,
                          emptyLabel: 'Tanpa batas'.tr,
                          invalid: _invalid,
                          onChanged: () => _changed(() {}),
                        ),
                      ),
                    ],
                  ),
                  if (_invalid)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Minimal lebih besar dari maksimal'.tr,
                        style: DuneText.body(
                          context,
                          size: 12.5,
                          weight: FontWeight.w500,
                          color: tokens.danger,
                        ),
                      ),
                    ),
                ],
                if (widget.showDate) ...[
                  const SizedBox(height: 22),
                  Text('Tanggal'.tr, style: label),
                  const SizedBox(height: 10),
                  _DateBox(
                    range: _range,
                    onTap: _pickRange,
                    onClear: () => _changed(() => _range = null),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: DuneButton(
            label: ctaLabel,
            onPressed: _invalid
                ? null
                : () => Navigator.of(context).pop(_value),
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final FilterCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = DuneCategory.color(tokens, category.color.toARGB32());
    return Semantics(
      button: true,
      selected: selected,
      label: category.name,
      excludeSemantics: true,
      child: DunePress(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.sel();
            onTap();
          },
          child: SizedBox(
            width: 74,
            height: 78,
            child: Column(
              children: [
                SizedBox(
                  width: 50,
                  height: 50,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      DuneRingFrame(
                        on: selected,
                        radius: 25,
                        color: color,
                        child: Container(
                          width: 50,
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: 0.16),
                          ),
                          child: Icon(
                            DuneCategory.icon(category.iconKey),
                            size: 22,
                            color: color,
                          ),
                        ),
                      ),
                      Positioned(
                        top: -1,
                        right: 0,
                        child: AnimatedScale(
                          scale: selected ? 1 : 0,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: DuneTokens.night.accent,
                            ),
                            child: Icon(
                              DuneIcons.centang,
                              size: 13,
                              color: DuneTokens.night.background,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 12.5,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? tokens.text : tokens.textSoft,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak nominal 54 piksel: keterangan kecil di atas, angka di bawahnya.
class _AmountBox extends StatelessWidget {
  const _AmountBox({
    super.key,
    required this.controller,
    required this.label,
    required this.emptyLabel,
    required this.invalid,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String emptyLabel;
  final bool invalid;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final empty = value.text.isEmpty;
        return Container(
          height: 54,
          padding: const EdgeInsets.fromLTRB(16, 2.5, 12, 0),
          decoration: _boxDecoration(
            tokens,
            border: invalid ? tokens.danger : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                empty ? emptyLabel : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.body(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: tokens.textMuted,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 24,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    _Grouping(),
                  ],
                  onChanged: (_) => onChanged(),
                  cursorColor: tokens.accent,
                  style: DuneText.body(
                    context,
                    size: 15.5,
                    weight: FontWeight.w600,
                    height: 1.4,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    prefixText: empty ? null : 'Rp ',
                    prefixStyle: DuneText.body(
                      context,
                      size: 15.5,
                      weight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({
    required this.range,
    required this.onTap,
    required this.onClear,
  });

  final DateTimeRange? range;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final r = range;
    final text = r == null
        ? 'Semua tanggal'.tr
        : r.start == r.end
        ? DateLabel.day(r.start)
        : r.start.year == r.end.year
        ? '${r.start.day} ${AppLanguage.monthShort(r.start.month)} – ${DateLabel.day(r.end)}'
        : '${DateLabel.day(r.start)} – ${DateLabel.day(r.end)}';
    return DunePress(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 54,
          padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
          decoration: _boxDecoration(tokens),
          child: Row(
            children: [
              Icon(DuneIcons.kalender, size: 22, color: tokens.textSoft),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (r != null)
                      Text(
                        '@count hari'.trParams({
                          'count': '${r.end.difference(r.start).inDays + 1}',
                        }),
                        style: DuneText.body(
                          context,
                          size: 12,
                          weight: FontWeight.w400,
                          color: tokens.textMuted,
                          height: 1.4,
                        ),
                      ),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 15.5,
                        weight: FontWeight.w600,
                        color: r == null ? tokens.textMuted : tokens.text,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (r != null)
                Semantics(
                  button: true,
                  label: 'Hapus tanggal'.tr,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onClear,
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        DuneIcons.tutup,
                        size: 20,
                        color: tokens.textMuted,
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

BoxDecoration _boxDecoration(DuneTokens tokens, {Color? border}) =>
    BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      color: tokens.panelTop,
      border: Border.all(
        color:
            border ??
            (tokens.isDay
                ? tokens.controlRim.withValues(alpha: 0.14)
                : tokens.panelRim.withValues(alpha: 0.12)),
      ),
    );

class _Grouping extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = formatIdrPlain(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
