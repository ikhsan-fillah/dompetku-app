import 'dart:async';

/// Memanggil [onNewDay] sekali setiap tanggal berganti selagi app terbuka.
///
/// Periode seperti "Bulan ini" baru dihitung ulang saat data dimuat ulang;
/// tanpa ini layar yang dibiarkan terbuka lewat tengah malam tetap memakai
/// tanggal kemarin. Saat app kembali dari latar belakang pemuatan ulang sudah
/// dikirim sendiri, jadi cukup panggil [start] lagi untuk menyetel ulang jam.
class DayChangeWatcher {
  DayChangeWatcher({required this.onNewDay, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final void Function() onNewDay;
  final DateTime Function() _clock;

  Timer? _timer;
  late DateTime _seen;

  void start() {
    _seen = _today();
    _schedule();
  }

  void dispose() => _timer?.cancel();

  DateTime _today() {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  void _schedule() {
    _timer?.cancel();
    final now = _clock();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(midnight.difference(now) + const Duration(seconds: 1), () {
      final today = _today();
      if (today != _seen) {
        _seen = today;
        onNewDay();
      }
      _schedule();
    });
  }
}
