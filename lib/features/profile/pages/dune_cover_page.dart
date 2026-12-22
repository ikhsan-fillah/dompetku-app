import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../services/profile_cover_service.dart';
import '../widgets/dune_cover.dart';

/// Atur sampul Profil: pilih gambar, urutan geser, posisi, atau foto sendiri.
class DuneCoverPage extends StatefulWidget {
  const DuneCoverPage({super.key, this.pickPhoto});

  /// Pengganti galeri HP, untuk test.
  final Future<String?> Function()? pickPhoto;

  @override
  State<DuneCoverPage> createState() => _DuneCoverPageState();
}

class _DuneCoverPageState extends State<DuneCoverPage> {
  final _service = Get.find<ProfileCoverService>();
  late ProfileCover _viewing = _service.order.first;
  late CoverFrame _gestureStart;
  late Offset _focalStart;

  static Future<String?> _fromGallery() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 88,
    );
    return file?.path;
  }

  Future<void> _addPhoto() async {
    try {
      final path = await (widget.pickPhoto ?? _fromGallery)();
      if (path == null) return;
      await _service.setPhoto(path);
      if (mounted) setState(() => _viewing = ProfileCover.photo);
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        context: context,
        title: 'Foto tidak bisa dibuka. Coba pilih foto lain.'.tr,
        kind: ToastKind.error,
      );
    }
  }

  Future<void> _removePhoto() async {
    await _service.removePhoto();
    if (mounted) setState(() => _viewing = _service.order.first);
  }

  void _toggle(ProfileCover cover) {
    AppHaptics.sel();
    if (_service.toggle(cover)) {
      setState(() => _viewing = cover);
      return;
    }
    AppToast.show(
      context: context,
      title: 'Profil butuh paling sedikit satu sampul.'.tr,
      kind: ToastKind.info,
    );
  }

  /// Menggeser gambar tepat mengikuti jari, juga saat diperbesar.
  void _move(ScaleUpdateDetails details, Size size) {
    final ratio = _service.ratioOf(_viewing);
    if (ratio == null) return;
    final zoom = (_gestureStart.zoom * details.scale).clamp(
      1.0,
      CoverFrame.maxZoom,
    );
    final slot = size.height / size.width;
    // Ukuran gambar yang menutup bidang, lalu sisa yang bisa digeser.
    final width = size.width * zoom * (ratio < slot ? slot / ratio : 1);
    final height = size.width * zoom * (ratio < slot ? slot : ratio);
    final moved = details.localFocalPoint - _focalStart;
    double pan(double start, double delta, double spare) =>
        spare < 1 ? start : start - 2 * delta / spare;
    _service.setFrame(
      _viewing,
      CoverFrame(
        zoom: zoom,
        x: pan(_gestureStart.x, moved.dx, width - size.width),
        y: pan(_gestureStart.y, moved.dy, height - size.height),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => DuneScope(
      isDay: appearance == Appearance.duneDay,
      child: Builder(builder: _page),
    ),
  );

  Widget _page(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final previewHeight = width * duneCoverRatio;
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            width: width,
            height: previewHeight,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onScaleStart: _viewing.isAdjustable
                  ? (details) {
                      _gestureStart = _service.frameOf(_viewing);
                      _focalStart = details.localFocalPoint;
                    }
                  : null,
              onScaleUpdate: _viewing.isAdjustable
                  ? (details) => _move(details, Size(width, previewHeight))
                  : null,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: DuneCover(key: ValueKey(_viewing), cover: _viewing),
              ),
            ),
          ),
          if (_viewing.isAdjustable)
            Positioned.fill(
              bottom: null,
              child: SafeArea(
                child: Center(
                  child: IgnorePointer(
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: const Color(0x9E140C08),
                      ),
                      child: Text(
                        'Seret gambar untuk mengatur posisi'.tr,
                        textAlign: TextAlign.center,
                        style: DuneText.body(
                          context,
                          size: 13,
                          weight: FontWeight.w600,
                          color: const Color(0xFFF6E7CC),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            top: previewHeight - 14,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                border: Border(top: BorderSide(color: tokens.panelRim)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(tokens.glassTop, tokens.background),
                    tokens.background,
                  ],
                ),
              ),
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Sampul Profil'.tr,
                              style: DuneText.title(context, size: 22),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: width * 0.4),
                          child: DuneButton(
                            label: 'Sudah'.tr,
                            onPressed: Get.back,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Angka menunjukkan urutan geser. Ketuk angkanya untuk melepas gambar dari Profil.'
                          .tr,
                      style: DuneText.body(
                        context,
                        size: 14,
                        color: tokens.textSoft,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Obx(() => _grid(context)),
                    // Di bawah kotak gambar, supaya kotaknya tidak bergeser.
                    if (_viewing.isAdjustable) ...[
                      const SizedBox(height: 8),
                      _zoomRow(context),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _zoomRow(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Row(
      children: [
        Text(
          'Perbesar'.tr,
          style: DuneText.body(context, size: 14, weight: FontWeight.w600),
        ),
        Expanded(
          child: Obx(() {
            final frame = _service.frameOf(_viewing);
            return Slider(
              value: frame.zoom,
              min: 1,
              max: CoverFrame.maxZoom,
              activeColor: tokens.accent,
              inactiveColor: tokens.text.withValues(alpha: 0.2),
              label: '${(frame.zoom * 100).round()}%',
              semanticFormatterCallback: (value) => '${(value * 100).round()}%',
              onChanged: (value) => _service.setFrame(
                _viewing,
                CoverFrame(zoom: value, x: frame.x, y: frame.y),
              ),
            );
          }),
        ),
        if (_viewing == ProfileCover.photo)
          TextButton(
            onPressed: _removePhoto,
            style: TextButton.styleFrom(
              foregroundColor: tokens.danger,
              minimumSize: const Size(48, 48),
            ),
            child: Text('Hapus'.tr),
          ),
      ],
    );
  }

  Widget _grid(BuildContext context) {
    final photo = _service.photo.value;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 14.0;
        final width = (box.maxWidth - gap * 2) / 3;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final cover in ProfileCover.values)
              SizedBox(
                width: width,
                child: cover == ProfileCover.photo && photo == null
                    ? _AddPhotoTile(onTap: _addPhoto)
                    : _CoverTile(
                        cover: cover,
                        number: _service.order.indexOf(cover) + 1,
                        viewing: cover == _viewing,
                        onView: () => setState(() => _viewing = cover),
                        onToggle: () => _toggle(cover),
                      ),
              ),
          ],
        );
      },
    );
  }
}

class _CoverTile extends StatelessWidget {
  const _CoverTile({
    required this.cover,
    required this.number,
    required this.viewing,
    required this.onView,
    required this.onToggle,
  });

  final ProfileCover cover;

  /// Urutan geser mulai dari 1; 0 bila tidak tampil di Profil.
  final int number;
  final bool viewing;
  final VoidCallback onView;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final name = cover.label.tr;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 111 / 102,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                button: true,
                selected: viewing,
                label: 'Lihat @name'.trParams({'name': name}),
                child: GestureDetector(
                  onTap: onView,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        width: viewing ? 2.5 : 1,
                        color: viewing ? tokens.accent : tokens.controlRim,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: DuneCover(cover: cover, fade: false),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: Semantics(
                  checked: number > 0,
                  label: 'Tampilkan @name di Profil'.trParams({'name': name}),
                  excludeSemantics: true,
                  onTap: onToggle,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggle,
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: SizedBox.square(
                          dimension: 26,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: number > 0
                                  ? const Color(0xFFF29A4A)
                                  : const Color(0x80140C08),
                              border: Border.all(
                                width: 1.5,
                                color: const Color(0xFFFFE3BF),
                              ),
                            ),
                            child: Center(
                              child: number > 0
                                  ? MediaQuery.withNoTextScaling(
                                      child: Text(
                                        '$number',
                                        style: DuneText.body(
                                          context,
                                          size: 14,
                                          height: 1,
                                          weight: FontWeight.w800,
                                          color: const Color(0xFF1A0F08),
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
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
        const SizedBox(height: 7),
        _TileLabel(name),
      ],
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 111 / 102,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: tokens.panelTop,
                    border: Border.all(width: 1.5, color: tokens.controlRim),
                  ),
                  child: Icon(DuneIcons.galeri, size: 26, color: tokens.accent),
                ),
              ),
              const SizedBox(height: 7),
              _TileLabel(ProfileCover.photo.label.tr),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileLabel extends StatelessWidget {
  const _TileLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    textAlign: TextAlign.center,
    style: DuneText.body(
      context,
      size: 12.5,
      height: 1.3,
      weight: FontWeight.w600,
    ),
  );
}
