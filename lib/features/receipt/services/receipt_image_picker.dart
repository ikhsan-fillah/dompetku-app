import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:image_picker/image_picker.dart';

enum ReceiptImageSource { camera, gallery }

/// Mengambil gambar struk. Mengembalikan path file, atau null bila dibatalkan.
/// Dapat melempar exception platform (misalnya izin kamera ditolak);
/// pemanggil bertugas menampilkan pesannya.
abstract class ReceiptImagePicker {
  Future<String?> pick(ReceiptImageSource source);

  /// Android dapat mematikan aplikasi saat kamera terbuka. Panggil saat start
  /// untuk mengambil foto yang hilang.
  Future<String?> recoverLostImage();
}

class DeviceReceiptImagePicker implements ReceiptImagePicker {
  DeviceReceiptImagePicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pick(ReceiptImageSource source) async {
    if (source == ReceiptImageSource.camera) {
      final scanned = await _scanWithDocumentScanner();
      if (scanned.handled) return scanned.path;
    }
    final file = await _picker.pickImage(
      source: source == ReceiptImageSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 90,
    );
    return file?.path;
  }

  /// Kamera pemindai dokumen (tepi terdeteksi, diluruskan, dipotong). Bila
  /// pemindai tidak tersedia di perangkat (mis. tanpa Google Play Services),
  /// `handled` false dan pemanggil memakai kamera biasa. Izin kamera ditolak
  /// tetap dilempar agar pesan kesalahan yang sama tampil.
  Future<({bool handled, String? path})> _scanWithDocumentScanner() async {
    try {
      final result = await CunningDocumentScanner.scanDocuments(noOfPages: 1);
      final images = result?.images;
      return (
        handled: true,
        path: images == null || images.isEmpty ? null : images.first,
      );
    } on CunningDocumentScannerException catch (e) {
      if (e.code == 'permission_denied') rethrow;
      return (handled: false, path: null);
    }
  }

  @override
  Future<String?> recoverLostImage() async {
    final response = await _picker.retrieveLostData();
    if (response.isEmpty) return null;
    final files = response.files;
    if (files == null || files.isEmpty) return null;
    return files.first.path;
  }
}
