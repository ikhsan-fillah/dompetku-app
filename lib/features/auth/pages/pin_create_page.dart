import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/services/pin_service.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/auth_scaffold.dart';
import '../widgets/dune_auth.dart';
import '../widgets/pin_pad.dart';

/// Create PIN dua langkah: masukkan 6 digit, lalu konfirmasi.
class PinCreatePage extends StatefulWidget {
  const PinCreatePage({
    super.key,
    required this.pinService,
    required this.onCreated,
  });

  final PinService pinService;
  final VoidCallback onCreated;

  @override
  State<PinCreatePage> createState() => _PinCreatePageState();
}

class _PinCreatePageState extends State<PinCreatePage> {
  static const _length = 6;

  String _first = '';
  String _value = '';
  bool _confirming = false;
  bool _saving = false;
  String? _error;
  PinOutcome _outcome = PinOutcome.none;

  void _onDigit(String digit) {
    if (_saving || _outcome != PinOutcome.none || _value.length >= _length) {
      return;
    }
    setState(() {
      _value += digit;
      _error = null;
    });
    if (_value.length == _length) _complete();
  }

  void _onDelete() {
    if (_saving || _value.isEmpty) return;
    setState(() => _value = _value.substring(0, _value.length - 1));
  }

  Future<void> _complete() async {
    if (!_confirming) {
      setState(() {
        _first = _value;
        _value = '';
        _confirming = true;
      });
      return;
    }
    if (_value != _first) {
      // PIN pertama tetap disimpan: pengguna hanya mengetik ulang yang kedua.
      setState(() => _outcome = PinOutcome.wrong);
      await Future<void>.delayed(
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : DunePinDots.wrongDuration,
      );
      if (!mounted) return;
      setState(() {
        _value = '';
        _outcome = PinOutcome.none;
        _error = 'PIN tidak cocok. Coba lagi.'.tr;
      });
      return;
    }
    setState(() => _saving = true);
    await widget.pinService.create(_value);
    if (!mounted) return;
    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) => AuthModeSwitch(
    dune: _dune,
    classic: (context) => _classic(context),
  );

  Widget _dune(BuildContext context) => DunePinScreen(
    title: _confirming ? 'Konfirmasi PIN kamu'.tr : 'Buat PIN'.tr,
    titleTop: 134,
    subtitle: _confirming
        ? 'Ketik PIN yang sama sekali lagi.'.tr
        : 'Cadangan saat biometrik tidak tersedia. Jika kamu lupa PIN, datamu tidak bisa dibuka, hanya bisa dihapus.'
              .tr,
    dotsTop: 280,
    value: _value,
    length: _length,
    outcome: _outcome,
    error: _error,
    onDigit: _onDigit,
    onDelete: _onDelete,
    enabled: !_saving && _outcome == PinOutcome.none,
    footerTop: 778,
    footer: _confirming
        ? null
        : Text(
            'Setelah ini, ketik PIN yang sama sekali lagi'.tr,
            style: DuneText.body(
              context,
              size: 14,
              weight: FontWeight.w400,
              color: DuneTokens.of(context).textSoft,
            ),
          ),
  );

  Widget _classic(BuildContext context) {
    return AuthFrame(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _confirming ? 'Konfirmasi PIN kamu'.tr : 'Buat PIN'.tr,
              textAlign: TextAlign.center,
              style: Skin.of(context).display(context, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              'Cadangan opsional saat biometrik tidak tersedia. Jika kamu lupa PIN, datamu tidak bisa dibuka. Kamu hanya bisa menghapusnya.'
                  .tr,
              textAlign: TextAlign.center,
              style: Skin.of(
                context,
              ).body(context, size: 13, color: Skin.of(context).mut),
            ),
            const SizedBox(height: 32),
            if (_error != null) ...[
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: Skin.of(context).body(
                  context,
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: Skin.of(context).alert,
                ),
              ),
              const SizedBox(height: 12),
            ],
            PinPad(
              value: _value,
              length: _length,
              onDigit: _onDigit,
              onDelete: _onDelete,
            ),
            const Spacer(),
            Icon(LucideIcons.lock, size: 16, color: Skin.of(context).mut),
          ],
        ),
      ),
    );
  }
}
