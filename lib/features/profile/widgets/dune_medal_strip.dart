import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../medals/data/medal_repository.dart';
import '../../medals/models/medal.dart';

/// Deret medali di Profil (L48, `korsel`): medali yang sudah didapat
/// berjajar saling menumpuk, 48 px dengan jarak 37 px. Digeser ke samping bila
/// lebih dari muat; yang menjauh dari tepi kiri mengecil sedikit supaya
/// terasa berlapis. Di kanan tertulis "N dari 12". Diketuk membuka Medali.
class DuneMedalStrip extends StatefulWidget {
  const DuneMedalStrip({super.key, this.earned});

  /// Untuk pratinjau dan tes; bila kosong dibaca dari [MedalRepository].
  final List<MedalKey>? earned;

  static const size = 48.0;
  static const step = 37.0;

  @override
  State<DuneMedalStrip> createState() => _DuneMedalStripState();
}

class _DuneMedalStripState extends State<DuneMedalStrip> {
  final _scroll = ScrollController();
  List<MedalKey>? _earned;

  @override
  void initState() {
    super.initState();
    _earned = widget.earned;
    if (_earned == null) _load();
  }

  bool? _visible;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tab Profil tetap hidup: baca ulang medali saat ia tampil lagi.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && _visible == false && widget.earned == null) _load();
    _visible = visible;
  }

  Future<void> _load() async {
    if (!Get.isRegistered<MedalRepository>()) {
      setState(() => _earned = const []);
      return;
    }
    try {
      final all = await Get.find<MedalRepository>().getAll();
      if (mounted) setState(() => _earned = [for (final m in all) m.key]);
    } catch (_) {
      if (mounted) setState(() => _earned = const []);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final earned = _earned ?? const <MedalKey>[];
    final empty = earned.isEmpty;
    // Belum ada medali: tiga yang terkunci, samar, supaya barisnya tidak
    // kosong dan jelas apa yang bisa dikejar.
    final shown = empty ? MedalKey.values.take(3).toList() : earned;
    final total = MedalKey.values.length;
    final width =
        DuneMedalStrip.step * (shown.length - 1) + DuneMedalStrip.size;
    return Semantics(
      button: true,
      label: '@earned dari @total medali'.trParams({
        'earned': '${earned.length}',
        'total': '$total',
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Get.toNamed(AppRoutes.medals),
        child: SizedBox(
          height: DuneMedalStrip.size,
          child: Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: ClipRect(
                    child: SingleChildScrollView(
                      controller: _scroll,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      physics: const BouncingScrollPhysics(),
                      child: SizedBox(
                        width: width,
                        height: DuneMedalStrip.size,
                        child: AnimatedBuilder(
                          animation: _scroll,
                          builder: (context, _) {
                            final offset = _scroll.hasClients
                                ? _scroll.offset
                                : 0.0;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // Yang lebih awal di atas yang berikutnya.
                                for (final (i, key)
                                    in shown.indexed.toList().reversed)
                                  Positioned(
                                    left: i * DuneMedalStrip.step,
                                    child: _Medal(
                                      key: ValueKey('medal-${key.asset}'),
                                      medal: key,
                                      locked: empty,
                                      // Menjauh dari tepi kiri: 1 sampai 0,94.
                                      scale:
                                          1 -
                                          0.06 *
                                              ((i * DuneMedalStrip.step -
                                                          offset) /
                                                      280)
                                                  .clamp(0.0, 1.0),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 12, right: 20),
                child: Text(
                  '@earned dari @total'.trParams({
                    'earned': '${earned.length}',
                    'total': '$total',
                  }),
                  key: const Key('profile-medal-count'),
                  style: DuneText.body(
                    context,
                    size: 14,
                    weight: FontWeight.w600,
                    color: tokens.isDay
                        ? const Color(0xFF7C3806)
                        : tokens.accent,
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

class _Medal extends StatelessWidget {
  const _Medal({
    super.key,
    required this.medal,
    required this.locked,
    required this.scale,
  });

  final MedalKey medal;
  final bool locked;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Opacity(
      opacity: locked ? 0.3 : 1,
      child: Transform.scale(
        scale: scale,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Image.asset(
            DuneArt.medal(medal.asset),
            width: DuneMedalStrip.size,
            height: DuneMedalStrip.size,
            cacheWidth: (DuneMedalStrip.size * ratio).ceil(),
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
