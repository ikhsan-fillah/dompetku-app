import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/shared_prefs_service.dart';
import '../../../core/theme/dune/dune_assets.dart';

/// Bagian gambar yang terlihat: perbesaran dan titik tengahnya (-1 sampai 1).
class CoverFrame {
  const CoverFrame({this.zoom = 1, this.x = 0, this.y = 0});

  static const maxZoom = 2.5;

  final double zoom;
  final double x;
  final double y;

  CoverFrame clamped() => CoverFrame(
    zoom: zoom.clamp(1.0, maxZoom),
    x: x.clamp(-1.0, 1.0),
    y: y.clamp(-1.0, 1.0),
  );
}

/// Sampul Profil tema Dune. [storageKey] tersimpan di HP, jangan diubah.
enum ProfileCover {
  gold('emas', 'Paul dan Alia', DuneArt.coverGold),
  faces('wajah', 'Mata biru', DuneArt.coverFaces),
  desert(
    'gurun',
    'Gurun Arrakis',
    DuneArt.desert,
    ratio: 2796 / 1290,
    frame: CoverFrame(y: -0.38),
  ),
  worm(
    'cacing',
    'Cacing pasir',
    DuneArt.wormGiant,
    ratio: 1.5,
    frame: CoverFrame(zoom: 1.1, y: -0.44),
  ),
  moon(
    'bulan',
    'Bulan terbit',
    DuneArt.moonrise,
    ratio: 2796 / 1290,
    frame: CoverFrame(y: 0.08),
  ),
  photo('foto', 'Foto sendiri', null);

  const ProfileCover(
    this.storageKey,
    this.label,
    this.art, {
    this.ratio,
    this.frame = const CoverFrame(),
  });

  final String storageKey;

  /// Nama Indonesia, sekaligus kunci terjemahan.
  final String label;

  /// Null untuk foto pengguna.
  final DuneArt? art;

  /// Tinggi dibagi lebar. Null: gambarnya pas dan tidak bisa diatur.
  final double? ratio;
  final CoverFrame frame;

  bool get isAdjustable => ratio != null || this == photo;
}

class CoverPhoto {
  const CoverPhoto({required this.file, required this.ratio});

  final File file;

  /// Tinggi dibagi lebar.
  final double ratio;
}

/// Menyimpan sampul yang dipilih, urutannya, posisinya, dan foto pengguna.
/// Fotonya hanya disalin ke folder app, tidak dikirim ke mana pun.
class ProfileCoverService extends GetxService {
  ProfileCoverService(
    this._preferences, {
    Future<Directory> Function() directory = getApplicationDocumentsDirectory,
  }) : _directory = directory;

  static const defaultOrder = [ProfileCover.gold, ProfileCover.faces];

  final SharedPrefsService _preferences;
  final Future<Directory> Function() _directory;

  /// Sampul yang tampil di Profil, berurutan. Tidak pernah kosong.
  final order = <ProfileCover>[...defaultOrder].obs;
  final photo = Rxn<CoverPhoto>();
  final _frames = <ProfileCover, CoverFrame>{}.obs;

  Timer? _saveTimer;

  CoverFrame frameOf(ProfileCover cover) => _frames[cover] ?? cover.frame;

  double? ratioOf(ProfileCover cover) =>
      cover == ProfileCover.photo ? photo.value?.ratio : cover.ratio;

  @override
  void onInit() {
    super.onInit();
    unawaited(load());
  }

  @override
  void onClose() {
    _saveTimer?.cancel();
    super.onClose();
  }

  Future<void> load() async {
    try {
      final raw = await _preferences.getProfileCovers();
      if (raw == null) return;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final frames = json['posisi'] as Map<String, dynamic>? ?? const {};
      final photoJson = json['foto'] as Map<String, dynamic>?;
      if (photoJson != null) {
        final file = File(
          '${(await _directory()).path}/${photoJson['berkas']}',
        );
        if (file.existsSync()) {
          photo.value = CoverPhoto(
            file: file,
            ratio: (photoJson['rasio'] as num).toDouble(),
          );
        }
      }
      for (final cover in ProfileCover.values) {
        if (frames[cover.storageKey] case [
          final num zoom,
          final num x,
          final num y,
        ]) {
          _frames[cover] = CoverFrame(
            zoom: zoom.toDouble(),
            x: x.toDouble(),
            y: y.toDouble(),
          ).clamped();
        }
      }
      final saved = [
        for (final key in json['urutan'] as List<dynamic>? ?? const [])
          for (final cover in ProfileCover.values)
            if (cover.storageKey == key &&
                (cover != ProfileCover.photo || photo.value != null))
              cover,
      ];
      order.assignAll(saved.isEmpty ? defaultOrder : saved);
    } catch (_) {
      // Simpanan rusak: sampul bawaan tetap tampil.
    }
  }

  /// Menambah atau melepas sampul. False bila yang dilepas tinggal satu.
  bool toggle(ProfileCover cover) {
    if (!order.contains(cover)) {
      order.add(cover);
    } else if (order.length == 1) {
      return false;
    } else {
      order.remove(cover);
    }
    unawaited(_save());
    return true;
  }

  void setFrame(ProfileCover cover, CoverFrame frame) {
    _frames[cover] = frame.clamped();
    // Dipanggil di setiap gerakan jari; simpan setelah jari berhenti.
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _save);
  }

  /// Menyalin [path] ke folder app dan langsung menampilkannya di Profil.
  /// Melempar exception bila berkasnya bukan gambar yang bisa dibaca.
  Future<void> setPhoto(String path) async {
    final ratio = await _readRatio(path);
    final old = photo.value;
    final name = 'sampul-${DateTime.now().millisecondsSinceEpoch}.jpg';
    final file = await File(path).copy('${(await _directory()).path}/$name');
    photo.value = CoverPhoto(file: file, ratio: ratio);
    _frames.remove(ProfileCover.photo);
    if (!order.contains(ProfileCover.photo)) order.add(ProfileCover.photo);
    await _save();
    await _delete(old);
  }

  Future<void> removePhoto() async {
    final old = photo.value;
    order.remove(ProfileCover.photo);
    if (order.isEmpty) order.assignAll(defaultOrder);
    _frames.remove(ProfileCover.photo);
    photo.value = null;
    await _save();
    await _delete(old);
  }

  /// Dipanggil setelah "Hapus semua data", saat preferensi sudah kosong.
  static Future<void> resetIfRegistered() async {
    if (!Get.isRegistered<ProfileCoverService>()) return;
    final service = Get.find<ProfileCoverService>();
    service._saveTimer?.cancel();
    final old = service.photo.value;
    service.photo.value = null;
    service._frames.clear();
    service.order.assignAll(defaultOrder);
    await _delete(old);
  }

  static Future<double> _readRatio(String path) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final ratio = descriptor.height / descriptor.width;
    descriptor.dispose();
    buffer.dispose();
    return ratio;
  }

  static Future<void> _delete(CoverPhoto? photo) async {
    try {
      await photo?.file.delete();
    } catch (_) {
      // Berkasnya sudah tidak ada.
    }
  }

  Future<void> _save() async {
    _saveTimer?.cancel();
    final current = photo.value;
    try {
      await _preferences.setProfileCovers(
        jsonEncode({
          'urutan': [for (final cover in order) cover.storageKey],
          'posisi': {
            for (final MapEntry(key: cover, value: frame) in _frames.entries)
              cover.storageKey: [frame.zoom, frame.x, frame.y],
          },
          if (current != null)
            'foto': {
              'berkas': current.file.uri.pathSegments.last,
              'rasio': current.ratio,
            },
        }),
      );
    } catch (_) {
      // Pilihan tetap berlaku sampai app ditutup.
    }
  }
}
