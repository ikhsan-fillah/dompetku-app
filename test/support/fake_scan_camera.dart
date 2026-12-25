import 'package:dompetku_app/features/receipt/services/receipt_sight.dart';
import 'package:dompetku_app/features/receipt/services/scan_camera.dart';
import 'package:flutter/widgets.dart';

/// Kamera palsu untuk layar Pindai: tanpa perangkat keras. Keadaannya diatur
/// langsung dari tes.
class FakeScanCamera extends ScanCamera {
  FakeScanCamera({
    ScanCameraState state = ScanCameraState.ready,
    bool autoDetect = true,
    ReceiptSight sight = ReceiptSight.searching,
    this.hasTorch = true,
    this.capturePath = '/tmp/struk.jpg',
    this.preview,
  }) : _state = state,
       _auto = autoDetect,
       _sight = sight;

  ScanCameraState _state;
  bool _auto;
  ReceiptSight _sight;
  double _progress = 0;
  bool _torch = false;
  int captures = 0;
  int starts = 0;

  /// Isi pratinjau (render): latar tekstur dan struk contoh.
  final Widget? preview;

  /// Hasil [capture]; null berarti gagal.
  String? capturePath;

  @override
  final bool hasTorch;

  @override
  ScanCameraState get state => _state;

  @override
  bool get autoDetect => _auto;

  @override
  ReceiptSight get sight => _sight;

  @override
  double get steadyProgress => _progress;

  @override
  bool get torchOn => _torch;

  void emit({
    ScanCameraState? state,
    bool? autoDetect,
    ReceiptSight? sight,
    double? progress,
  }) {
    _state = state ?? _state;
    _auto = autoDetect ?? _auto;
    _sight = sight ?? _sight;
    _progress = progress ?? _progress;
    notifyListeners();
  }

  @override
  Future<void> start() async {
    starts++;
    if (_state == ScanCameraState.failed) notifyListeners();
  }

  @override
  Widget buildPreview(BuildContext context) => preview ?? const SizedBox();

  @override
  Future<void> setTorch(bool on) async {
    _torch = on;
    notifyListeners();
  }

  @override
  Future<String?> capture() async {
    captures++;
    return capturePath;
  }
}
