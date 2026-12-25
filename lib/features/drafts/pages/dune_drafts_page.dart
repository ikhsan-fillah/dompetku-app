import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constant/domain_enums.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_round_button.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_swipe_row.dart';
import '../../autodetect/services/auto_detect_service.dart';
import '../controllers/draft_controller.dart';
import '../models/draft_model.dart';
import 'drafts_page.dart';

/// Layar Draf di tema Dune (L19, L64): tumpukan kartu kaca cair, geser kanan
/// untuk simpan dan kiri untuk buang, tiga tombol bulat, dan keadaan kosong
/// berlatar bulan. Fungsinya sama dengan versi klasik; logika (kategori,
/// urungkan, konfirmasi semua) dipakai bersama dari `drafts_page.dart`.
class DuneDraftsBody extends StatelessWidget {
  const DuneDraftsBody({
    super.key,
    required this.controller,
    required this.onConfirmAll,
  });

  final DraftController controller;
  final VoidCallback onConfirmAll;

  @override
  Widget build(BuildContext context) => Obx(() {
    final state = controller.state.value;
    final empty = state.status == ResourceStatus.empty;
    return DunePage(
      scene: empty ? DuneScene.kosongDraf : DuneScene.draf,
      title: 'Draf'.tr,
      child: switch (state.status) {
        ResourceStatus.idle || ResourceStatus.loading => const ListSkeleton(),
        ResourceStatus.error => Center(
          child: DuneMessage(
            icon: DuneIcons.peringatan,
            title: state.message ?? 'Gagal memuat draf.'.tr,
            action: DuneButton(
              label: 'Coba lagi'.tr,
              onPressed: controller.load,
            ),
          ),
        ),
        ResourceStatus.empty => const _EmptyDrafts(),
        ResourceStatus.success => _Deck(
          drafts: state.data ?? const <DraftModel>[],
          controller: controller,
          onConfirmAll: onConfirmAll,
        ),
      },
    );
  });
}

/// L64: teks di tengah-bawah bulan; bila akses notifikasi mati ada jalan ke
/// halaman Deteksi.
class _EmptyDrafts extends StatefulWidget {
  const _EmptyDrafts();

  @override
  State<_EmptyDrafts> createState() => _EmptyDraftsState();
}

class _EmptyDraftsState extends State<_EmptyDrafts> {
  bool _accessOff = false;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<AutoDetectService>()) {
      Get.find<AutoDetectService>().isAccessEnabled().then((on) {
        if (mounted && !on) setState(() => _accessOff = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Stack(
      children: [
        // Acuan: judul di y 430 pada bingkai 844; kepala halaman setinggi 100.
        Positioned(
          left: 32,
          right: 32,
          top: 330,
          child: Column(
            children: [
              Text(
                'Belum ada draf'.tr,
                textAlign: TextAlign.center,
                style: DuneText.title(context, size: 26),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Pembayaran yang terdeteksi akan muncul di sini.'.tr,
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 14.1,
                    weight: FontWeight.w400,
                    color: tokens.textSoft,
                    height: 1.55,
                  ),
                ),
              ),
              if (_accessOff) ...[
                const SizedBox(height: 22),
                DuneButton(
                  label: 'Aktifkan deteksi'.tr,
                  icon: DuneIcons.deteksi,
                  kind: DuneButtonKind.ghost,
                  onPressed: () => Get.toNamed(AppRoutes.autoDetect),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Warna lencana app pembayaran: merek, bukan palet Dune.
Color _brand(DuneTokens tokens, String source) {
  final key = source.toLowerCase();
  if (key.contains('gopay')) return const Color(0xFF0B8F5C);
  if (key.contains('ovo')) return const Color(0xFF5B3A99);
  if (key.contains('dana')) return const Color(0xFF1E88E5);
  if (key.contains('shopee')) return const Color(0xFFD9541E);
  if (key.contains('bca')) return const Color(0xFF1B5FAA);
  if (key.contains('mandiri')) return const Color(0xFF1F4E8C);
  if (key.contains('bri')) return const Color(0xFF1A6FB5);
  if (key.contains('bni')) return const Color(0xFFD1652B);
  return tokens.isDay ? tokens.accent : tokens.accent.withValues(alpha: 0.85);
}

String _initials(String source) {
  final text = source.trim();
  if (text.isEmpty) return '?';
  final parts = text.split(RegExp(r'\s+'));
  if (parts.length > 1) return (parts[0][0] + parts[1][0]).toUpperCase();
  return text.length <= 2
      ? text.toUpperCase()
      : '${text[0].toUpperCase()}${text[1].toLowerCase()}';
}

String _when(DraftModel draft) {
  final at = draft.detectedAt.toLocal();
  final time =
      '${at.hour.toString().padLeft(2, '0')}.'
      '${at.minute.toString().padLeft(2, '0')}';
  return '${DateLabel.relativeDay(at)}, $time';
}

/// Tumpukan kartu, tiga tombol, dan petunjuk geser.
class _Deck extends StatefulWidget {
  const _Deck({
    required this.drafts,
    required this.controller,
    required this.onConfirmAll,
  });

  final List<DraftModel> drafts;
  final DraftController controller;
  final VoidCallback onConfirmAll;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> {
  int _front = 0;
  final _cardKey = GlobalKey<_FrontCardState>();

  @override
  void didUpdateWidget(_Deck old) {
    super.didUpdateWidget(old);
    // Urungkan mengembalikan draf ke tempatnya; bawa ia ke depan tumpukan.
    if (widget.drafts.length > old.drafts.length) {
      final before = {for (final d in old.drafts) d.id};
      final index = widget.drafts.indexWhere((d) => !before.contains(d.id));
      if (index >= 0) _front = index;
    }
  }

  void _next() => setState(() => _front += 1);

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final drafts = widget.drafts;
    final n = drafts.length;
    final front = _front % n;
    final top = drafts[front];
    return SingleChildScrollView(
      child: SizedBox(
        height: 700,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 24,
              right: 24,
              top: 12,
              child: Text(
                'Periksa sebelum dicatat'.tr,
                maxLines: 1,
                style: DuneText.title(context, size: 27).copyWith(height: 1.2, letterSpacing: -0.6),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 50,
              child: Text(
                '@count pembayaran menunggu konfirmasi'.trParams({
                  'count': '$n',
                }),
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  color: tokens.textSoft,
                  height: 1.55,
                ),
              ),
            ),
            // Dua lapis di belakang: kaca tipis tanpa blur (blur hanya di
            // kartu depan, batas dua per halaman).
            if (n > 2)
              _Layer(left: 41, top: 168, height: 279, onTap: _next),
            if (n > 1)
              _Layer(left: 33, top: 140, height: 295, onTap: _next),
            Positioned(
              left: 24,
              right: 24,
              top: 112,
              height: 310,
              child: _FrontCard(
                key: _cardKey,
                draft: top,
                controller: widget.controller,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 512,
              child: _Actions(
                onDismiss: () => _cardKey.currentState?.fling(false),
                onEdit: () => openEditDraft(context, widget.controller, top),
                onSave: () => _cardKey.currentState?.fling(true),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 606,
              child: Text(
                'Geser kanan untuk simpan, kiri untuk buang'.tr,
                textAlign: TextAlign.center,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  color: tokens.textSoft,
                  height: 1.55,
                ),
              ),
            ),
            if (n > 1)
              Positioned(
                left: 0,
                right: 0,
                top: 640,
                child: Center(
                  child: DunePress(
                    onTap: widget.onConfirmAll,
                    child: Semantics(
                      button: true,
                      label: 'Konfirmasi semua'.tr,
                      excludeSemantics: true,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              DuneIcons.centang,
                              size: 18,
                              color: tokens.isDay ? tokens.accent : tokens.gold,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Konfirmasi semua'.tr,
                              style: DuneText.body(
                                context,
                                size: 14,
                                weight: FontWeight.w700,
                                color: tokens.isDay
                                    ? tokens.accent
                                    : tokens.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Layer extends StatelessWidget {
  const _Layer({
    required this.left,
    required this.top,
    required this.height,
    required this.onTap,
  });

  final double left;
  final double top;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Positioned(
      left: left,
      right: left,
      top: top,
      height: height,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              color: tokens.glassBase,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tokens.glassFill.first.withValues(alpha: 0.5),
                  tokens.glassFill.last.withValues(alpha: 0.5),
                ],
              ),
              border: Border.all(
                color: tokens.glassRim.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.onDismiss,
    required this.onEdit,
    required this.onSave,
  });

  final VoidCallback onDismiss;
  final VoidCallback onEdit;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        DuneRoundButton(
          icon: DuneIcons.tutup,
          label: 'Buang draf'.tr,
          size: 68,
          iconSize: 26,
          iconColor: tokens.danger,
          glossy: true,
          onTap: () {
            AppHaptics.tick();
            onDismiss();
          },
        ),
        const SizedBox(width: 26),
        DuneRoundButton(
          icon: DuneIcons.ubah,
          label: 'Ubah draf'.tr,
          glossy: true,
          size: 54,
          iconSize: 22,
          onTap: () {
            AppHaptics.tick();
            onEdit();
          },
        ),
        const SizedBox(width: 26),
        Semantics(
          button: true,
          label: 'Simpan draf'.tr,
          excludeSemantics: true,
          child: Tooltip(
            message: 'Simpan draf'.tr,
            child: DunePress(
              onTap: () {
                AppHaptics.press();
                onSave();
              },
              child: Container(
                width: 68,
                height: 68,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(DuneTokens.night.earn, const Color(0xFFFFFFFF), 0.62)!,
                      Color.lerp(DuneTokens.night.earn, const Color(0xFFFFFFFF), 0.12)!,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: DuneTokens.night.earn.withValues(alpha: 0.35),
                      blurRadius: 16,
                      spreadRadius: -4,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  DuneIcons.centang,
                  size: 26,
                  color: DuneTokens.night.background,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Keputusan geser kartu draf Dune: angka yang sama dengan [DuneSwipeRow].
/// Kanan = simpan, kiri = buang; lemparan cepat melewati 60 juga menentukan.
DraftSwipe duneDraftSwipeDecision(double dx, double velocity) {
  final fling =
      dx.abs() > DuneSwipeRow.flingFrom &&
      velocity.abs() > DuneSwipeRow.flingSpeed &&
      velocity.sign == dx.sign;
  if (dx > DuneSwipeRow.editAt || (fling && dx > 0)) return DraftSwipe.confirm;
  if (dx < -DuneSwipeRow.deleteAt || (fling && dx < 0)) {
    return DraftSwipe.dismiss;
  }
  return DraftSwipe.none;
}

/// Kartu depan: isi, geser dua tahap (kanan simpan, kiri buang), dan tombol.
class _FrontCard extends StatefulWidget {
  const _FrontCard({super.key, required this.draft, required this.controller});

  final DraftModel draft;
  final DraftController controller;

  @override
  State<_FrontCard> createState() => _FrontCardState();
}

class _FrontCardState extends State<_FrontCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);
  Tween<double>? _tween;
  Curve _curve = Curves.easeOut;
  double _dx = 0;
  bool _busy = false;
  bool _armed = false;

  bool get _reduce => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  DraftModel get draft => widget.draft;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final tween = _tween;
      if (tween != null) {
        setState(() => _dx = tween.transform(_curve.transform(_anim.value)));
      }
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _moveTo(double target, int ms, Curve curve) async {
    if (!mounted) return;
    if (_reduce || ms == 0) {
      setState(() => _dx = target);
      return;
    }
    _tween = Tween(begin: _dx, end: target);
    _curve = curve;
    _anim.duration = Duration(milliseconds: ms);
    try {
      await _anim.forward(from: 0);
    } on TickerCanceled {
      // Dilepas di tengah gerak.
    }
  }

  Future<void> _back() => _moveTo(0, 320, Curves.easeOutBack);

  /// Menyentuh lagi kartu yang masih bergerak menghentikan geraknya.
  void _onStart(DragStartDetails _) {
    if (!_busy) _anim.stop();
  }

  /// Jarak dan rasanya sama dengan geser baris Transaksi: kanan menentukan
  /// lewat 90 (tertahan mulai 110), kiri (membuang) baru lewat 180.
  void _onUpdate(DragUpdateDetails d) {
    if (_busy) return;
    final dx = d.delta.dx;
    var next = _dx + dx;
    if (next > DuneSwipeRow.resistAt && dx > 0) {
      final free = math.max(0.0, DuneSwipeRow.resistAt - _dx);
      next = _dx + free + (dx - free) * 0.35;
    }
    setState(() => _dx = next);
    final armed =
        next >= DuneSwipeRow.editAt || next <= -DuneSwipeRow.deleteAt;
    if (armed && !_armed) AppHaptics.lift();
    _armed = armed;
  }

  Future<void> _onEnd(DragEndDetails d) async {
    if (_busy) return;
    _armed = false;
    switch (duneDraftSwipeDecision(_dx, d.velocity.pixelsPerSecond.dx)) {
      case DraftSwipe.none:
        await _back();
      case DraftSwipe.confirm:
        await _commit(true);
      case DraftSwipe.dismiss:
        await _commit(false);
    }
  }

  /// Dipakai juga oleh tombol bulat: kartu terbang keluar lalu diputuskan.
  Future<void> fling(bool save) async {
    if (_busy) return;
    await _commit(save);
  }

  Future<void> _commit(bool save) async {
    _busy = true;
    final width = MediaQuery.sizeOf(context).width;
    final side = save ? 1.0 : -1.0;
    final controller = widget.controller;
    if (save) {
      // Kategori kosong: meminta kategori selagi kartu masih di tempat.
      var target = draft;
      if (draft.categoryId == null) {
        final id = await pickDraftCategory(context, controller, draft);
        if (!mounted) return;
        if (id == null) {
          _busy = false;
          await _back();
          return;
        }
        target = draft.copyWith(categoryId: id);
      }
      await _moveTo(side * width * 1.1, 280, Curves.easeIn);
      final ok = await controller.confirm(target);
      if (ok) {
        AppHaptics.success();
        return;
      }
      AppToast.show(
        title: controller.error.value ?? 'Gagal mengonfirmasi. Coba lagi.'.tr,
        kind: ToastKind.error,
      );
    } else {
      await _moveTo(side * width * 1.1, 280, Curves.easeIn);
      if (!mounted) return;
      if (await dismissDraftWithUndo(controller, draft)) return;
    }
    if (!mounted) return;
    _busy = false;
    await _back();
  }

  Widget _content(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final income = draft.kind == TransactionType.income;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        // Teks besar: isi kartu bisa digulir, tidak meluap.
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 23, 22, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _brand(tokens, draft.source),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  _initials(draft.source),
                  style: DuneText.body(
                    context,
                    size: 13,
                    weight: FontWeight.w800,
                    color: const Color(0xFFFFFFFF),
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.source.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 15,
                        weight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                    Text(
                      _when(draft),
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w400,
                        color: tokens.textSoft,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 31),
          Text(
            '${income ? '+ ' : ''}${formatIdr(draft.amount)}',
            maxLines: 1,
            style: DuneText.amount(
              context,
              size: 44,
              color: income ? tokens.earn : null,
            ).copyWith(height: 1.55),
          ),
          if (draft.merchant != null && draft.merchant!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
              draft.merchant!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DuneText.body(
                context,
                size: 16,
                weight: FontWeight.w400,
                                height: 1.55,
              ),
            ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 25),
            child: _Chips(draft: draft, controller: widget.controller),
          ),
        ],
      ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final progress = draftSwipeProgress(
      _dx,
      threshold: _dx > 0 ? DuneSwipeRow.editAt : DuneSwipeRow.deleteAt,
    );
    final saving = _dx > 0;
    final stamp = progress > 0.12
        ? Positioned(
            top: 20,
            left: saving ? 22 : null,
            right: saving ? null : 22,
            child: IgnorePointer(
              child: Opacity(
                opacity: progress,
                child: Transform.rotate(
                  angle: (saving ? -1 : 1) * 8 * math.pi / 180,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: saving ? tokens.earn : tokens.danger,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      (saving ? 'Simpan' : 'Buang').tr.toUpperCase(),
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w800,
                        color: saving ? tokens.earn : tokens.danger,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
        : null;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onStart,
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      onHorizontalDragCancel: () {
        if (!_busy) _back();
      },
      child: Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: 'Simpan draf'.tr): () => fling(true),
          CustomSemanticsAction(label: 'Buang draf'.tr): () => fling(false),
        },
        child: Transform.translate(
          offset: Offset(_dx, 0),
          child: Transform.rotate(
            angle: draftSwipeRotation(_dx),
            alignment: Alignment.bottomCenter,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DuneGlass(
                    radius: 34,
                    padding: EdgeInsets.zero,
                    child: tokens.isDay
                        ? DecoratedBox(
                            // Siang: kaca lebih putih di atas, menyerap pasir
                            // di bawah, seperti acuan.
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0, 0.55, 1],
                                colors: [
                                  tokens.glassFill.first.withValues(alpha: 0.9),
                                  tokens.glassFill.first.withValues(alpha: 0.55),
                                  tokens.glassFill.first.withValues(alpha: 0.2),
                                ],
                              ),
                            ),
                            child: _content(context),
                          )
                        : _content(context),
                  ),
                ),
                if (stamp != null) stamp,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip kategori dan "Ganti kategori" langsung di kartu.
class _Chips extends StatelessWidget {
  const _Chips({required this.draft, required this.controller});

  final DraftModel draft;
  final DraftController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final category = controller.categoryOf(draft);
    Future<void> change() async {
      final id = await pickDraftCategory(context, controller, draft);
      if (id == null || id == draft.categoryId) return;
      final ok = await controller.changeCategory(draft, id);
      if (!ok && context.mounted) {
        AppToast.show(
          context: context,
          title:
              controller.error.value ?? 'Gagal menyimpan perubahan.'.tr,
          kind: ToastKind.error,
        );
      }
    }

    // Wrap: pada teks besar chip turun ke baris berikutnya.
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (category != null) ...[
          _Pill(
            key: const Key('draft-category'),
            label: category.displayName,
            icon: DuneCategory.icon(category.iconKey),
            filled: true,
            onTap: change,
          ),
          _Pill(label: 'Ganti kategori'.tr, onTap: change),
        ] else
          _Pill(
            key: const Key('draft-category'),
            label: 'Pilih kategori'.tr,
            onTap: change,
          ),
      ],
    );
  });
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final ink = filled
        ? (tokens.isDay ? const Color(0xFFFFF6E8) : tokens.background)
        : (tokens.isDay ? tokens.textSoft : tokens.gold);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: DunePress(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: EdgeInsets.symmetric(horizontal: icon == null ? 16 : 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: filled
                ? tokens.text
                : (tokens.isDay
                      ? tokens.glassFill.first.withValues(alpha: 0.85)
                      : tokens.background.withValues(alpha: 0.6)),
            border: filled ? null : Border.all(color: tokens.controlRim),
          ),
          child: Center(
            widthFactor: 1,
            child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: ink),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.body(
                  context,
                  size: 13,
                  weight: FontWeight.w600,
                  color: ink,
                  height: 1.2,
                ),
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
