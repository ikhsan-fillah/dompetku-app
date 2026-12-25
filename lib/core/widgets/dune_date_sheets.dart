import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../i18n/app_language.dart';
import '../theme/dune/dune_theme.dart';
import '../theme/dune/dune_tokens.dart';
import 'dune/dune_button.dart';
import 'dune/dune_calendar.dart';
import 'dune/dune_drag_sheet.dart';
import 'dune/dune_press.dart';
import 'dune/dune_ring_chip.dart';
import 'dune/dune_scene.dart';
import 'dune/dune_surface.dart';

String _short(DateTime d) => '${d.day} ${AppLanguage.monthShort(d.month)}';

String _weekdayShort(DateTime d) =>
    const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][d.weekday - 1].tr;

/// Pilih tanggal bertema Dune (L26): lembar bulan di bawah langit malam,
/// mulai di y 292. Hari terpilih berupa bulan, matahari di Siang.
Future<DateTime?> showDuneDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? title,
}) => showDuneDragSheet<DateTime>(
  context,
  scene: DuneScene.lembarMalam,
  startY: 292,
  builder: (_) => _DateSheet(
    initial: initialDate,
    first: firstDate,
    last: lastDate,
    title: title,
  ),
);

/// Periode kustom bertema Dune (L27): kolom Dari dan Sampai, satu kalender
/// dengan pita di antara kedua ujung, lembar mulai di y 196. [editEnd]
/// membuka dengan kolom Sampai aktif.
Future<DateTimeRange?> showDuneRangePicker(
  BuildContext context, {
  required DateTimeRange initialRange,
  required DateTime firstDate,
  required DateTime lastDate,
  bool editEnd = false,
  String? title,
}) => showDuneDragSheet<DateTimeRange>(
  context,
  scene: DuneScene.lembarMalam,
  startY: 196,
  builder: (_) => _RangeSheet(
    initial: initialRange,
    first: firstDate,
    last: lastDate,
    editEnd: editEnd,
    title: title,
  ),
);

class _DateSheet extends StatefulWidget {
  const _DateSheet({
    required this.initial,
    required this.first,
    required this.last,
    required this.title,
  });

  final DateTime initial;
  final DateTime first;
  final DateTime last;
  final String? title;

  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<_DateSheet> {
  late DateTime _selected = duneDay(widget.initial);

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DuneSheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Inset(
            child: SizedBox(
              height: 34,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        widget.title ?? 'Pilih tanggal'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DuneText.title(context, size: 22),
                      ),
                    ),
                  ),
                  Text(
                    '${AppLanguage.weekdayLong(_selected.weekday)}, ${_short(_selected)}',
                    style: DuneText.body(
                      context,
                      size: 15,
                      weight: FontWeight.w600,
                      color: tokens.isDay
                          ? Color.lerp(
                              tokens.accent,
                              const Color(0xFF000000),
                              0.2,
                            )
                          : Color.lerp(
                              tokens.accent,
                              const Color(0xFFFFFFFF),
                              0.3,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 21),
          DuneCalendar(
            initialMonth: _selected,
            firstDate: widget.first,
            lastDate: widget.last,
            start: _selected,
            onDayTap: (day) => setState(() => _selected = day),
          ),
          const Spacer(),
          _Inset(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: DuneButton(
                    label: 'Batal'.tr,
                    kind: DuneButtonKind.ghost,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  flex: 8,
                  child: DuneButton(
                    label: 'Pilih'.tr,
                    onPressed: () => Navigator.of(context).pop(_selected),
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

class _RangeSheet extends StatefulWidget {
  const _RangeSheet({
    required this.initial,
    required this.first,
    required this.last,
    required this.editEnd,
    required this.title,
  });

  final DateTimeRange initial;
  final DateTime first;
  final DateTime last;
  final bool editEnd;
  final String? title;

  @override
  State<_RangeSheet> createState() => _RangeSheetState();
}

class _RangeSheetState extends State<_RangeSheet> {
  late DateTime _start = duneDay(widget.initial.start);
  late DateTime _end = duneDay(widget.initial.end);
  late bool _editingEnd = widget.editEnd;
  late DateTime _focus = widget.editEnd ? _end : _start;

  /// Mengetuk "Dari" mengisi awal lalu pindah ke "Sampai". Di "Sampai",
  /// tanggal sebelum awal menjadi awal yang baru.
  void _tap(DateTime day) => setState(() {
    if (!_editingEnd) {
      _start = day;
      if (_end.isBefore(day)) _end = day;
      _editingEnd = true;
    } else if (day.isBefore(_start)) {
      _start = day;
    } else {
      _end = day;
    }
  });

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final days = _end.difference(_start).inDays + 1;
    return DuneSheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Inset(
            child: SizedBox(
              height: 34,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: Text(
                    widget.title ?? 'Periode kustom'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.title(context, size: 22),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 21),
          _Inset(
            child: Row(
              children: [
                Expanded(
                  child: _Field(
                    label: 'Dari'.tr,
                    value: '${_weekdayShort(_start)}, ${_short(_start)}',
                    active: !_editingEnd,
                    onTap: () => setState(() {
                      _editingEnd = false;
                      _focus = _start;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Field(
                    label: 'Sampai'.tr,
                    value: '${_weekdayShort(_end)}, ${_short(_end)}',
                    active: _editingEnd,
                    onTap: () => setState(() {
                      _editingEnd = true;
                      _focus = _end;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DuneCalendar(
            initialMonth: _focus,
            firstDate: widget.first,
            lastDate: widget.last,
            start: _start,
            end: _end,
            onDayTap: _tap,
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              '@count hari dipilih'.trParams({'count': '$days'}),
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w400,
                color: tokens.textSoft,
              ),
            ),
          ),
          const Spacer(),
          _Inset(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: DuneButton(
                    label: 'Batal'.tr,
                    kind: DuneButtonKind.ghost,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  flex: 8,
                  child: DuneButton(
                    label: 'Terapkan'.tr,
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(DateTimeRange(start: _start, end: _end)),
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

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final glow = tokens.isDay
        ? Color.lerp(tokens.accent, const Color(0xFF000000), 0.2)!
        : Color.lerp(tokens.accent, const Color(0xFFFFFFFF), 0.3)!;
    return Semantics(
      button: true,
      selected: active,
      label: '$label $value',
      excludeSemantics: true,
      child: DunePress(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: DuneRingFrame(
            on: active,
            radius: 20,
            color: glow,
            child: DuneThinGlass(
              radius: 20,
              tint: active ? glow.withValues(alpha: 0.17) : null,
              edgeProgress: active ? 0 : 1,
              child: Container(
                height: 62,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.centerLeft,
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
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 16,
                        weight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi lembar bertepi 20 piksel; kalender sendiri selebar lembar.
class _Inset extends StatelessWidget {
  const _Inset({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: child,
  );
}
