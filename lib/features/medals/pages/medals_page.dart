import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/skin_card.dart';
import '../data/medal_repository.dart';
import '../models/medal.dart';
import '../models/medal_info.dart';
import 'dune_medals_view.dart';
import '../services/medal_watcher.dart';

/// Dua belas medali: yang sudah didapat berwarna dan bertanggal, yang belum
/// samar dengan syaratnya. Yang baru didapat diberi tanda "Baru" sekali.
class MedalsPage extends StatefulWidget {
  const MedalsPage({super.key});

  @override
  State<MedalsPage> createState() => _MedalsPageState();
}

class _MedalsPageState extends State<MedalsPage> {
  Map<MedalKey, DateTime>? _earned;
  Set<String> _fresh = const {};
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final watcher = Get.isRegistered<MedalWatcher>()
          ? Get.find<MedalWatcher>()
          : null;
      await watcher?.check();
      final fresh = watcher?.newKeys.toSet() ?? <String>{};
      final all = await Get.find<MedalRepository>().getAll();
      if (!mounted) return;
      setState(() {
        _earned = {for (final m in all) m.key: m.earnedAt};
        _fresh = fresh;
        _failed = false;
      });
      await watcher?.markSeen();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: Builder(
              builder: (context) =>
                  DunePage(title: 'Medali'.tr, child: _body(context)),
            ),
          )
        : Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  AppTitleBar(title: 'Medali'.tr),
                  const SizedBox(height: AppSpacing.gap),
                  Expanded(child: _body(context)),
                ],
              ),
            ),
          ),
  );

  Widget _body(BuildContext context) {
    final skin = Skin.of(context);
    final earned = _earned;
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Gagal memuat medali.'.tr,
            textAlign: TextAlign.center,
            style: skin.body(context, color: skin.ink2),
          ),
        ),
      );
    }
    if (earned == null) {
      return const Center(child: AppSpinner());
    }
    if (skin.isDune) {
      return DuneMedalsView(earned: earned, fresh: _fresh);
    }
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 32 - 12) / 2;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            Text(
              '@earned dari @total medali'.trParams({
                'earned': '${earned.length}',
                'total': '${MedalKey.values.length}',
              }),
              key: const Key('medals-count'),
              style: skin.display(context, size: 20),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final key in MedalKey.values)
                  SizedBox(
                    width: width,
                    child: _MedalCard(
                      medal: key,
                      earnedAt: earned[key],
                      isNew: _fresh.contains(key.asset),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MedalCard extends StatelessWidget {
  const _MedalCard({
    required this.medal,
    required this.earnedAt,
    required this.isNew,
  });

  final MedalKey medal;
  final DateTime? earnedAt;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final got = earnedAt != null;
    final name = (skin.isDune ? medal.duneName : medal.classicName).tr;
    final date = earnedAt?.toLocal();
    final status = got
        ? 'Diraih @date'.trParams({
            'date':
                '${date!.day} ${AppLanguage.monthShort(date.month)} ${date.year}',
          })
        : 'Belum diraih'.tr;
    final emblem = skin.isDune
        ? Image.asset(
            medal.image,
            width: 84,
            height: 84,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _fallback(skin, got),
          )
        : _fallback(skin, got);
    return Semantics(
      container: true,
      label:
          '$name. ${medal.requirement.tr} $status${isNew ? ". ${'Baru'.tr}" : ''}',
      excludeSemantics: true,
      child: SkinCard(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        child: Column(
          children: [
            Opacity(opacity: got ? 1 : 0.35, child: emblem),
            const SizedBox(height: 10),
            Text(
              name,
              key: Key('medal-${medal.asset}'),
              textAlign: TextAlign.center,
              style: skin.body(context, size: 13, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              medal.requirement.tr,
              textAlign: TextAlign.center,
              style: skin.body(context, size: 11, color: skin.mut),
            ),
            const SizedBox(height: 8),
            Text(
              status,
              textAlign: TextAlign.center,
              style: skin.body(
                context,
                size: 11,
                weight: FontWeight.w600,
                color: got ? skin.accent : skin.mut,
              ),
            ),
            if (isNew) ...[
              const SizedBox(height: 6),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: skin.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  child: Text(
                    'Baru'.tr,
                    style: skin.body(
                      context,
                      size: 11,
                      weight: FontWeight.w800,
                      color: skin.onInk,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fallback(Skin skin, bool got) => Container(
    width: 64,
    height: 64,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: skin.accentSoft,
      border: Border.all(color: got ? skin.accent : skin.line),
    ),
    child: Icon(
      got ? medal.icon : LucideIcons.lock,
      size: 28,
      color: got ? skin.accent : skin.mut,
    ),
  );
}
