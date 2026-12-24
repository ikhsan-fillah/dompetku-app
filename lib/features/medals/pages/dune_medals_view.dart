import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../models/medal.dart';
import '../models/medal_info.dart';
import '../widgets/dune_coin.dart';
import '../widgets/dune_medal_carousel.dart';

/// Isi halaman Medali bertema Dune: korsel tiga koin di atas, nama dan syarat
/// medali terpilih, lalu koleksi tiga kolom. Yang belum didapat gelap tetapi
/// syaratnya tetap terbaca. Letak menurut `ukuran/DuneMedali.md`; tinggi
/// kepala halaman (tombol kembali dan judul) sudah ditangani `DunePage`.
class DuneMedalsView extends StatefulWidget {
  const DuneMedalsView({super.key, required this.earned, required this.fresh});

  final Map<MedalKey, DateTime> earned;

  /// Kunci medali yang baru didapat dan belum dilihat.
  final Set<String> fresh;

  @override
  State<DuneMedalsView> createState() => _DuneMedalsViewState();
}

class _DuneMedalsViewState extends State<DuneMedalsView> {
  static const _order = MedalInfo.duneOrder;
  final _scroll = ScrollController();
  late int _index = _initialIndex();

  /// Medali terakhir yang didapat; bila belum ada, yang pertama.
  int _initialIndex() {
    MedalKey? latest;
    for (final entry in widget.earned.entries) {
      if (latest == null || entry.value.isAfter(widget.earned[latest]!)) {
        latest = entry.key;
      }
    }
    final i = latest == null ? 0 : _order.indexOf(latest);
    return i < 0 ? 0 : i;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _select(int i) {
    setState(() => _index = i);
    if (_scroll.hasClients && _scroll.offset > 0) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduce) {
        _scroll.jumpTo(0);
      } else {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final selected = _order[_index];
    final earnedSet = widget.earned.keys.toSet();
    return ListView(
      key: const Key('medals-list'),
      controller: _scroll,
      padding: const EdgeInsets.only(top: 10, bottom: 48),
      children: [
        DuneMedalCarousel(
          medals: _order,
          earned: earnedSet,
          index: _index,
          onChanged: (i) => setState(() => _index = i),
        ),
        const SizedBox(height: 16),
        _Selected(medal: selected, earnedAt: widget.earned[selected]),
        const SizedBox(height: 29),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  'Koleksi'.tr,
                  style: DuneText.body(
                    context,
                    size: 16,
                    weight: FontWeight.w700,
                    color: tokens.text,
                    height: 25 / 16,
                  ),
                ),
              ),
              Text(
                '@earned dari @total'.trParams({
                  'earned': '${earnedSet.length}',
                  'total': '${_order.length}',
                }),
                key: const Key('medals-count'),
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w600,
                  color: tokens.textMuted,
                  height: 25 / 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13.5),
          child: LayoutBuilder(
            builder: (context, box) {
              final cell = box.maxWidth / 3;
              return Column(
                children: [
                  for (var row = 0; row < _order.length; row += 3)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var c = 0; c < 3; c++)
                            SizedBox(
                              width: cell,
                              child: _GridMedal(
                                medal: _order[row + c],
                                earnedAt: widget.earned[_order[row + c]],
                                isNew: widget.fresh.contains(
                                  _order[row + c].asset,
                                ),
                                selected: row + c == _index,
                                onTap: () => _select(row + c),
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
}

/// Nama dan syarat medali terpilih, bergantian dengan pegas halus.
class _Selected extends StatelessWidget {
  const _Selected({required this.medal, required this.earnedAt});

  final MedalKey medal;
  final DateTime? earnedAt;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final date = earnedAt?.toLocal();
    final status = date == null
        ? 'Belum diraih'.tr
        : 'Diraih @date'.trParams({
            'date':
                '${date.day} ${AppLanguage.monthShort(date.month)} ${date.year}',
          });
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Semantics(
        key: ValueKey(medal),
        container: true,
        label: '${medal.duneName.tr}. ${medal.requirement.tr} $status',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Text(
                medal.duneName.tr,
                textAlign: TextAlign.center,
                style: DuneText.body(
                  context,
                  size: 25,
                  weight: FontWeight.w700,
                  color: tokens.text,
                  height: 39 / 25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                medal.duneRequirement.tr,
                textAlign: TextAlign.center,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  color: tokens.textSoft,
                  height: 22 / 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridMedal extends StatelessWidget {
  const _GridMedal({
    required this.medal,
    required this.earnedAt,
    required this.isNew,
    required this.selected,
    required this.onTap,
  });

  final MedalKey medal;
  final DateTime? earnedAt;
  final bool isNew;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final got = earnedAt != null;
    final date = earnedAt?.toLocal();
    final status = got
        ? 'Diraih @date'.trParams({
            'date':
                '${date!.day} ${AppLanguage.monthShort(date.month)} ${date.year}',
          })
        : 'Belum diraih'.tr;
    return Semantics(
      button: true,
      selected: selected,
      container: true,
      label:
          '${medal.duneName.tr}. ${medal.requirement.tr} $status${isNew ? ". ${'Baru'.tr}" : ''}',
      excludeSemantics: true,
      child: DunePress(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  DuneSpringBuilder(
                    target: selected ? 1 : 0,
                    spring: DuneSprings.lentur,
                    builder: (context, v, child) =>
                        Transform.scale(scale: 1 + 0.06 * v, child: child),
                    child: DuneCoinFace(
                      medal: medal,
                      size: 98,
                      earned: got,
                      shine: false,
                      shadow: 0.5,
                    ),
                  ),
                  if (isNew)
                    Positioned(
                      right: -4,
                      top: -2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: tokens.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Text(
                            'Baru'.tr,
                            style: DuneText.body(
                              context,
                              size: 11,
                              weight: FontWeight.w800,
                              color: tokens.background,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                medal.duneName.tr,
                textAlign: TextAlign.center,
                style: DuneText.body(
                  context,
                  size: 13,
                  weight: FontWeight.w700,
                  color: got ? tokens.text : tokens.textMuted,
                  height: 20 / 13,
                ),
              ),
              Text(
                medal.duneRequirement.tr,
                textAlign: TextAlign.center,
                style: DuneText.body(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: tokens.textMuted,
                  height: 17 / 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
