import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'receipt_sight.dart';

enum ScanCameraState { starting, ready, failed }

/// Kamera untuk layar Pindai struk Dune. Dipisah dari layarnya supaya layar
/// bisa diuji dengan kamera palsu (tanpa perangkat keras).
abstract class ScanCamera extends ChangeNotifier {
  ScanCameraState get state;

  /// Deteksi "struk terlihat jelas" berjalan. Bila false, foto hanya diambil
  /// dengan mengetuk tombol rana, dan layar tidak boleh menjanjikan foto
  /// otomatis.
  bool get autoDetect;

  ReceiptSight get sight;

  /// Kemajuan 0 sampai 1 menuju foto otomatis (cincin pada tombol rana).
  double get steadyProgress;

  bool get hasTorch;
  bool get torchOn;

  /// Membuka kamera. Selesai dengan [state] `ready` atau `failed` (izin
  /// ditolak, tidak ada kamera, dan sebagainya); tidak melempar.
  Future<void> start();

  Widget buildPreview(BuildContext context);

  Future<void> setTorch(bool on);

  /// Mengambil foto dan mengembalikan path berkasnya; null bila gagal.
  Future<String?> capture();
}

/// Kamera sungguhan: paket `camera` untuk pratinjau dan foto, ML Kit teks
/// pada aliran gambar (satu bingkai tiap 700 ms) untuk mendeteksi struk.
/// Belum diuji di perangkat.
class DeviceScanCamera extends ScanCamera {
  DeviceScanCamera();

  static const _interval = Duration(milliseconds: 700);
  static const _maxErrors = 3;

  CameraController? _controller;
  TextRecognizer? _recognizer;
  final _detector = ReceiptSightDetector();
  ScanCameraState _state = ScanCameraState.starting;
  bool _auto = false;
  bool _torch = false;
  bool _busy = false;
  bool _disposed = false;
  int _errors = 0;
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  ReceiptSight _sight = ReceiptSight.searching;
  double _progress = 0;
  int _rotation = 90;

  @override
  ScanCameraState get state => _state;

  @override
  bool get autoDetect => _auto;

  @override
  ReceiptSight get sight => _sight;

  @override
  double get steadyProgress => _progress;

  @override
  bool get hasTorch => _controller?.value.isInitialized ?? false;

  @override
  bool get torchOn => _torch;

  @override
  Future<void> start() async {
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _rotation = back.sensorOrientation;
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      _controller = controller;
      await controller.initialize();
      if (_disposed) return;
      await controller.setFlashMode(FlashMode.off);
      _state = ScanCameraState.ready;
      await _startDetection(controller);
    } catch (_) {
      if (_disposed) return;
      _state = ScanCameraState.failed;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> _startDetection(CameraController controller) async {
    try {
      _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      await controller.startImageStream(_onFrame);
      _auto = true;
    } catch (_) {
      // Tanpa aliran gambar, rana manual tetap bisa dipakai.
      _auto = false;
    }
  }

  void _onFrame(CameraImage image) {
    if (_busy || _disposed) return;
    final now = DateTime.now();
    if (now.difference(_lastFrame) < _interval) return;
    _lastFrame = now;
    _busy = true;
    unawaited(_analyze(image).whenComplete(() => _busy = false));
  }

  Future<void> _analyze(CameraImage image) async {
    try {
      final input = _inputFor(image);
      final recognizer = _recognizer;
      if (input == null || recognizer == null) throw StateError('format');
      final text = await recognizer.processImage(input);
      if (_disposed) return;
      _errors = 0;
      var lines = 0;
      Rect? box;
      for (final block in text.blocks) {
        lines += block.lines.length;
        final r = block.boundingBox;
        box = box == null ? r : box.expandToInclude(r);
      }
      // Koordinat ML Kit memakai gambar yang sudah ditegakkan.
      final upright = _rotation == 90 || _rotation == 270
          ? Size(image.height.toDouble(), image.width.toDouble())
          : Size(image.width.toDouble(), image.height.toDouble());
      final at = DateTime.now();
      final next = _detector.update(
        lines: lines,
        box: box,
        image: upright,
        at: at,
      );
      final progress = _detector.progress(at);
      if (next != _sight || (progress - _progress).abs() > 0.02) {
        _sight = next;
        _progress = progress;
        notifyListeners();
      }
    } catch (_) {
      if (++_errors >= _maxErrors && _auto) {
        // Pembacaan terus gagal: berhenti menjanjikan foto otomatis.
        _auto = false;
        _detector.reset();
        _sight = ReceiptSight.searching;
        _progress = 0;
        unawaited(_stopStream());
        if (!_disposed) notifyListeners();
      }
    }
  }

  InputImage? _inputFor(CameraImage image) {
    final rotation = InputImageRotationValue.fromRawValue(_rotation);
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (rotation == null || format == null) return null;
    final okFormat = Platform.isAndroid
        ? format == InputImageFormat.nv21
        : format == InputImageFormat.bgra8888;
    if (!okFormat || image.planes.length != 1) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _stopStream() async {
    final controller = _controller;
    if (controller == null || !controller.value.isStreamingImages) return;
    try {
      await controller.stopImageStream();
    } catch (_) {}
  }

  @override
  Widget buildPreview(BuildContext context) {
    final controller = _controller;
    if (_state != ScanCameraState.ready ||
        controller == null ||
        !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    final size = controller.value.previewSize;
    if (size == null) return CameraPreview(controller);
    // Pratinjau dilaporkan lanskap; layar ini terkunci tegak.
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  @override
  Future<void> setTorch(bool on) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      await controller.setFlashMode(on ? FlashMode.torch : FlashMode.off);
      _torch = on;
      notifyListeners();
    } catch (_) {}
  }

  @override
  Future<String?> capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return null;
    try {
      await _stopStream();
      final file = await controller.takePicture();
      return file.path;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final controller = _controller;
    _controller = null;
    unawaited(_recognizer?.close());
    unawaited(() async {
      try {
        if (controller != null) {
          if (controller.value.isStreamingImages) {
            await controller.stopImageStream();
          }
          await controller.dispose();
        }
      } catch (_) {}
    }());
    super.dispose();
  }
}
