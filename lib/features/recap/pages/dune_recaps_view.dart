import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../services/recap_calculation_service.dart';
import '../widgets/dune_bloom.dart';
import '../widgets/dune_moon_phase.dart';
import 'monthly_recap_page.dart';
import 'yearly_recap_page.dart';

/// Daftar Rekap bertema Dune (L29): pil tahun, korsel kartu bulan bergambar
/// dengan tombol Putar, tiga angka ringkas, dan 12 bulan sebagai fase bulan
/// (makin penuh, makin besar belanjanya). Letak menurut `ukuran/DuneRekapDaftar.md`.
/// Data dan aksinya sama dengan tampilan klasik.
class DuneRecapsView extends StatelessWidget {
  const DuneRecapsView({
    super.key,
    required this.years,
    required this.year,
    required this.currentYear,
    required this.currentMonth,
    required this.hasData,
    required this.onSelectYear,
    required this.months,
    required this.previousDecember,
    required this.active,
    required this.topName,
  });

  /// Tahun yang punya catatan dan sekitarnya, dari yang terlama.
  final List<int> years;
  final int year;
  final int currentYear;
  final int currentMonth;
  final bool Function(int year) hasData;
  final ValueChanged<int> onSelectYear;

  /// 12 rekap bulan di [year] (indeks 0 = Januari).
  final List<MonthlyRecap> months;
  final MonthlyRecap previousDecember;

  /// Bulan yang punya data dan sudah tiba, dari Januari.
  final List<MonthlyRecap> active;
  final String? Function(MonthlyRecap recap) topName;

  bool get _isCurrent => year == currentYear;

  int get _total => active.fold(0, (sum, r) => sum + r.spent);

  MonthlyRecap? get _heaviest => active.isEmpty
      ? null
      : active.reduce((a, b) => b.spent > a.spent ? b : a);

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final heaviest = _heaviest;
    final total = _total;
    final avg = active.isEmpty ? 0 : (total / active.length).round();
    return ListView(
      key: const Key('recaps-dune-list'),
      padding: const EdgeInsets.only(top: 10, bottom: 48),
      children: [
        _YearPills(
          years: years,
          selected: year,
          currentYear: currentYear,
          enabled: hasData,
          onSelect: onSelectYear,
        ),
        const SizedBox(height: 14),
        _StoryCarousel(
          year: year,
          isCurrentYear: _isCurrent,
          currentMonth: currentMonth,
          months: active.reversed.toList(),
          topName: topName,
          activeMonths: active.length,
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Stat(
                  label: 'Total'.tr,
                  value: formatCompactIdr(total),
                  caption: '@count bulan'.trParams({
                    'count': '${active.length}',
                  }),
                ),
                _divider(tokens),
                _Stat(
                  label: 'Rata-rata'.tr,
                  value: formatCompactIdr(avg),
                  caption: 'per bulan'.tr,
                  inset: 15,
                ),
                _divider(tokens),
                _Stat(
                  label: 'Terbesar'.tr,
                  value: heaviest == null
                      ? '–'
                      : formatCompactIdr(heaviest.spent),
                  caption: heaviest == null
                      ? ''
                      : AppLanguage.monthLong(heaviest.month),
                  inset: 15,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 25),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Semantics(
            header: true,
            child: Text(
              'Bulan di @year'.trParams({'year': '$year'}),
              style: DuneText.body(
                context,
                size: 16,
                weight: FontWeight.w700,
                height: 25 / 16,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: Text(
            'Makin penuh bulannya, makin besar belanjanya. Persen dibanding bulan sebelumnya.'
                .tr,
            style: DuneText.body(
              context,
              size: 13,
              weight: FontWeight.w400,
              color: tokens.textMuted,
              height: 20 / 13,
            ),
          ),
        ),
        const SizedBox(height: 17),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.5),
          child: LayoutBuilder(
            builder: (context, box) {
              final cell = box.maxWidth / 4;
              return Column(
                children: [
                  for (var row = 0; row < 3; row++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var c = 0; c < 4; c++)
                            SizedBox(
                              width: cell,
                              child: _MonthMoon(
                                recap: months[row * 4 + c],
                                previous: row * 4 + c == 0
                                    ? previousDecember
                                    : months[row * 4 + c - 1],
                                isFuture:
                                    _isCurrent && row * 4 + c + 1 > currentMonth,
                                isCurrent:
                                    _isCurrent && row * 4 + c + 1 == currentMonth,
                                isHeaviest:
                                    heaviest != null &&
                                    active.length > 1 &&
                                    heaviest.month == row * 4 + c + 1,
                                peak: heaviest?.spent ?? 0,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _divider(DuneTokens tokens) => Container(
    width: 1,
    margin: const EdgeInsets.only(right: 0),
    color: tokens.hairline,
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.caption,
    this.inset = 0,
  });

  final String label;
  final String value;
  final String caption;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(left: inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: DuneText.body(
                context,
                size: 13,
                weight: FontWeight.w400,
                color: tokens.textMuted,
                height: 20 / 13,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: DuneText.body(
                  context,
                  size: 20,
                  weight: FontWeight.w700,
                  height: 31 / 20,
                ),
              ),
            ),
            Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DuneText.body(
                context,
                size: 12.5,
                weight: FontWeight.w400,
                color: tokens.textSoft,
                height: 19 / 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YearPills extends StatelessWidget {
  const _YearPills({
    required this.years,
    required this.selected,
    required this.currentYear,
    required this.enabled,
    required this.onSelect,
  });

  final List<int> years;
  final int selected;
  final int currentYear;
  final bool Function(int year) enabled;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final y in years)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: _Pill(
                  label: y == currentYear
                      ? '@year, sejauh ini'.trParams({'year': '$y'})
                      : '$y',
                  selected: y == selected,
                  onTap: enabled(y) ? () => onSelect(y) : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.selected, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final on = tokens.isDay ? const Color(0xFFFFF6E8) : const Color(0xFF110C0A);
    final off = tokens.isDay ? tokens.textSoft : const Color(0xFFD8B58A);
    final text = Text(
      label,
      style: DuneText.body(
        context,
        size: 13,
        weight: FontWeight.w600,
        color: selected
            ? on
            : onTap == null
            ? off.withValues(alpha: 0.5)
            : off,
        height: 1.2,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      excludeSemantics: true,
      label: label,
      child: DunePress(
        enabled: onTap != null && !selected,
        onTap: onTap == null
            ? null
            : () {
                if (!selected) AppHaptics.sel();
                onTap!();
              },
        child: DuneSpringBuilder(
          target: selected ? 1 : 0,
          spring: DuneSprings.lentur,
          builder: (context, v, child) => Container(
            height: 36 + (1 - v.clamp(0.0, 1.0)) * 2,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: Color.lerp(
                tokens.isDay
                    ? const Color(0x99FFFAF0)
                    : const Color(0x991F120B),
                tokens.text,
                v.clamp(0.0, 1.0),
              ),
              border: Border.all(
                color: Color.lerp(
                  tokens.controlRim,
                  const Color(0x00000000),
                  v.clamp(0.0, 1.0),
                )!,
              ),
              boxShadow: [
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.18 * v.clamp(0.0, 1.0)),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: child,
          ),
          child: text,
        ),
      ),
    );
  }
}

/// Satu bulan: gambar pemandangan menurut urutan, nama, belanja, dan tombol
/// Putar. Kartu terakhir adalah rekap tahunan.
class _StoryCarousel extends StatefulWidget {
  const _StoryCarousel({
    required this.year,
    required this.isCurrentYear,
    required this.currentMonth,
    required this.months,
    required this.topName,
    required this.activeMonths,
  });

  final int year;
  final bool isCurrentYear;
  final int currentMonth;
  final List<MonthlyRecap> months;
  final String? Function(MonthlyRecap recap) topName;
  final int activeMonths;

  static const cardWidth = 262.0;
  static const cardHeight = 226.0;
  static const gap = 12.0;

  @override
  State<_StoryCarousel> createState() => _StoryCarouselState();
}

class _StoryCarouselState extends State<_StoryCarousel> {
  final _scroll = ScrollController();

  static const _pitch = _StoryCarousel.cardWidth + _StoryCarousel.gap;

  int get _count => widget.months.length + 1;

  @override
  void didUpdateWidget(covariant _StoryCarousel old) {
    super.didUpdateWidget(old);
    if (old.year != widget.year && _scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _StoryCarousel.cardHeight,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        physics: const _SnapPhysics(itemExtent: _pitch),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        itemCount: _count,
        itemExtent: _pitch,
        itemBuilder: (context, i) {
          final card = i == widget.months.length
              ? _YearCard(
                  year: widget.year,
                  isSoFar: widget.isCurrentYear,
                  activeMonths: widget.activeMonths,
                )
              : _MonthCard(
                  recap: widget.months[i],
                  index: i,
                  isSoFar:
                      widget.isCurrentYear &&
                      widget.months[i].month == widget.currentMonth,
                  topName: widget.topName(widget.months[i]),
                );
          return AnimatedBuilder(
            animation: _scroll,
            child: Padding(
              padding: const EdgeInsets.only(right: _StoryCarousel.gap),
              child: card,
            ),
            builder: (context, child) {
              // Kedalaman hanya muncul saat digeser: diam, semua kartu rata.
              final focus = _scroll.hasClients ? _scroll.offset / _pitch : 0.0;
              final frac = focus - focus.round();
              final moving = 1 - math.pow(1 - 2 * frac.abs(), 2).toDouble();
              final dist = (i - focus).clamp(-1.0, 1.0);
              final reduce = MediaQuery.disableAnimationsOf(context);
              if (reduce || moving < 0.001) return child!;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0008)
                  ..rotateY(-dist * 0.2 * moving)
                  ..scaleByDouble(
                    1 - 0.07 * dist.abs() * moving,
                    1 - 0.07 * dist.abs() * moving,
                    1,
                    1,
                  ),
                child: child,
              );
            },
          );
        },
      ),
    );
  }
}

/// Berhenti tepat di tiap kartu.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({required this.itemExtent, super.parent});

  final double itemExtent;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(itemExtent: itemExtent, parent: buildParent(ancestor));

  double _target(ScrollMetrics position, double velocity) {
    var page = position.pixels / itemExtent;
    if (velocity < -200) {
      page = page.floorToDouble();
    } else if (velocity > 200) {
      page = page.ceilToDouble();
    } else {
      page = page.roundToDouble();
    }
    return (page * itemExtent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final target = _target(position, velocity);
    if ((target - position.pixels).abs() < 0.5) return null;
    return ScrollSpringSimulation(
      DuneSprings.halus,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.art,
    required this.imageOffset,
    required this.imageSize,
    required this.semantics,
    required this.onOpen,
    required this.children,
  });

  final DuneArt art;
  final Offset imageOffset;
  final Size imageSize;
  final String semantics;
  final void Function(BuildContext) onOpen;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (cardContext) => Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onOpen(cardContext),
          child: SizedBox(
            width: _StoryCarousel.cardWidth,
            height: _StoryCarousel.cardHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x59000000),
                    blurRadius: 24,
                    spreadRadius: -8,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Stack(
                  children: [
                    Positioned(
                      left: imageOffset.dx,
                      top: imageOffset.dy,
                      width: imageSize.width,
                      height: imageSize.height,
                      child: DuneImage(art, isDay: false),
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0, 0.42, 1],
                            colors: [
                              Color(0x1F140A04),
                              Color(0x00140A04),
                              Color(0xCC140A04),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ...children,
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

const _cardText = Color(0xFFFFF3E0);
const _cardSoft = Color(0xFFF3D9B8);

Widget _cardLabel(BuildContext context, String text) => Positioned(
  left: 18,
  top: 16,
  right: 18,
  child: Text(
    text,
    maxLines: 1,
    style: DuneText.body(
      context,
      size: 13,
      weight: FontWeight.w600,
      color: _cardText,
      height: 20 / 13,
    ),
  ),
);

Widget _cardTitle(BuildContext context, String text) => Positioned(
  left: 18,
  right: 18,
  top: 104,
  child: Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: DuneText.body(
      context,
      size: 28,
      weight: FontWeight.w700,
      color: _cardText,
      height: 31 / 28,
    ),
  ),
);

Widget _cardSub(BuildContext context, String text) => Positioned(
  left: 18,
  right: 18,
  top: 139,
  child: Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: DuneText.body(
      context,
      size: 13.5,
      weight: FontWeight.w400,
      color: _cardSoft,
      height: 21 / 13.5,
    ),
  ),
);

class _PlayPill extends StatelessWidget {
  const _PlayPill();

  @override
  Widget build(BuildContext context) => Positioned(
    left: 18,
    top: 172,
    child: Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8ECD6), Color(0xFFEBD8B6)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CustomPaint(size: Size(14, 14), painter: _PlayGlyph()),
          const SizedBox(width: 9),
          Text(
            'Putar'.tr,
            style: DuneText.body(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: const Color(0xFF1A0F08),
              height: 1.2,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PlayGlyph extends CustomPainter {
  const _PlayGlyph();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.1, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width * 0.1, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF1A0F08));
  }

  @override
  bool shouldRepaint(_PlayGlyph old) => false;
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.recap,
    required this.index,
    required this.isSoFar,
    required this.topName,
  });

  final MonthlyRecap recap;
  final int index;
  final bool isSoFar;
  final String? topName;

  @override
  Widget build(BuildContext context) {
    // Bulan terbaru bergambar gurun senja; yang lain bergantian.
    final (art, offset, size) = switch (index % 3) {
      0 => (DuneArt.duskFixed, const Offset(0, -150), const Size(262, 568)),
      1 => (DuneArt.hallFixed, const Offset(0, -210), const Size(262, 567)),
      _ => (DuneArt.nightFixed, const Offset(-20, -40), const Size(300, 650)),
    };
    final name = AppLanguage.monthLong(recap.month);
    final amount = formatIdr(recap.spent);
    final sub = topName == null
        ? amount
        : '@amount, terbanyak @name'.trParams({
            'amount': amount,
            'name': topName!,
          });
    return _CardShell(
      art: art,
      imageOffset: offset,
      imageSize: size,
      semantics: '$name ${recap.year}. $sub. ${'Putar'.tr}',
      onOpen: (card) => openBloom(
        card,
        MonthlyRecapPage(year: recap.year, month: recap.month),
      ),
      children: [
        Builder(
          builder: (context) => _cardLabel(
            context,
            isSoFar ? 'Sejauh ini'.tr : '${recap.year}',
          ),
        ),
        Builder(builder: (context) => _cardTitle(context, name)),
        Builder(builder: (context) => _cardSub(context, sub)),
        const _PlayPill(),
      ],
    );
  }
}

class _YearCard extends StatelessWidget {
  const _YearCard({
    required this.year,
    required this.isSoFar,
    required this.activeMonths,
  });

  final int year;
  final bool isSoFar;
  final int activeMonths;

  @override
  Widget build(BuildContext context) {
    final sub = isSoFar
        ? '@count bulan sejauh ini'.trParams({'count': '$activeMonths'})
        : '@count bulan'.trParams({'count': '$activeMonths'});
    return _CardShell(
      art: DuneArt.nightFixed,
      imageOffset: const Offset(-20, -40),
      imageSize: const Size(300, 650),
      semantics: '${'Rekap @year'.trParams({'year': '$year'})}. $sub. ${'Putar'.tr}',
      onOpen: (card) => openBloom(card, YearlyRecapPage(year: year)),
      children: [
        Builder(builder: (context) => _cardLabel(context, 'Tahunan'.tr)),
        Builder(
          builder: (context) => _cardTitle(
            context,
            'Rekap @year'.trParams({'year': '$year'}),
          ),
        ),
        Builder(builder: (context) => _cardSub(context, sub)),
        const _PlayPill(),
      ],
    );
  }
}

/// Satu bulan di kisi fase bulan: bulan, nama, belanja ringkas, dan perubahan
/// dari bulan sebelumnya (biru turun, merah naik). Bulan tanpa data atau yang
/// belum tiba gelap dan tidak bisa dibuka.
class _MonthMoon extends StatelessWidget {
  const _MonthMoon({
    required this.recap,
    required this.previous,
    required this.isFuture,
    required this.isCurrent,
    required this.isHeaviest,
    required this.peak,
  });

  final MonthlyRecap recap;
  final MonthlyRecap previous;
  final bool isFuture;
  final bool isCurrent;
  final bool isHeaviest;
  final int peak;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final label = AppLanguage.monthShort(recap.month);
    final dark = isFuture || !recap.hasData;
    final nameStyle = DuneText.body(
      context,
      size: 14,
      weight: FontWeight.w700,
      color: dark ? tokens.textMuted : tokens.text,
      height: 22 / 14,
    );
    final amountStyle = DuneText.body(
      context,
      size: 13,
      weight: FontWeight.w400,
      color: tokens.textSoft,
      height: 20 / 13,
    );
    if (dark) {
      return Semantics(
        label:
            '$label. ${isFuture ? 'belum tiba'.tr : 'tidak ada transaksi'.tr}',
        excludeSemantics: true,
        child: Column(
          children: [
            DuneMoonPhase(fraction: 0, dim: isFuture),
            const SizedBox(height: 8),
            Text(label, style: nameStyle),
            Text('–', style: amountStyle),
          ],
        ),
      );
    }
    final String change;
    final Color changeColor;
    final night = !tokens.isDay;
    final down = night ? const Color(0xFF8FD0F6) : const Color(0xFF124A70);
    final up = night ? const Color(0xFFFF8A68) : const Color(0xFF8A2A10);
    final hot = night ? const Color(0xFFFFC47C) : const Color(0xFF7C3806);
    if (isCurrent) {
      change = 'berjalan'.tr;
      changeColor = hot;
    } else if (isHeaviest) {
      change = 'terbesar'.tr;
      changeColor = hot;
    } else if (previous.spent <= 0) {
      change = '–';
      changeColor = tokens.textMuted;
    } else {
      final diff = recap.spent - previous.spent;
      final percent = (diff.abs() * 100 / previous.spent).round();
      change = diff == 0 ? '0%' : '${diff > 0 ? '+' : '\u2212'}$percent%';
      changeColor = diff == 0 ? tokens.textMuted : (diff > 0 ? up : down);
    }
    final ratio = peak <= 0 ? 1.0 : (recap.spent / peak).clamp(0.0, 1.0);
    final fraction = ((ratio - 0.25) / 0.75).clamp(0.12, 1.0);
    return Semantics(
      button: true,
      label:
          '${AppLanguage.monthLong(recap.month)}. ${formatCompactIdr(recap.spent)}. $change',
      excludeSemantics: true,
      child: Builder(
        builder: (cardContext) => DunePress(
          onTap: () => openBloom(
            cardContext,
            MonthlyRecapPage(year: recap.year, month: recap.month),
          ),
          child: Column(
            children: [
              DuneMoonPhase(fraction: fraction, glow: isHeaviest),
              const SizedBox(height: 8),
              Text(label, style: nameStyle),
              Text(formatCompactIdr(recap.spent), style: amountStyle),
              Text(
                change,
                style: DuneText.body(
                  context,
                  size: 12,
                  weight: FontWeight.w600,
                  color: changeColor,
                  height: 19 / 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
