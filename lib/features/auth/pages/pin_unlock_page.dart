import 'package:flutter/material.dart';
import '../../../core/widgets/dune/dune_confirm.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constant/app_constant.dart';
import '../../../core/services/local_data_reset_service.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_hold_button.dart';
import '../widgets/dune_auth.dart';
import '../../../core/widgets/auth_scaffold.dart';
import '../controllers/auth_controller.dart';
import '../widgets/pin_pad.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';

/// Unlock dengan PIN cadangan. Tautan "Use biometrics" hanya bila perangkat punya biometrik.
class PinUnlockPage extends StatefulWidget {
  const PinUnlockPage({super.key});

  @override
  State<PinUnlockPage> createState() => _PinUnlockPageState();
}

class _PinUnlockPageState extends State<PinUnlockPage> {
  static const _length = 6;

  final AuthController _auth = Get.find<AuthController>();
  String _value = '';
  String? _error;
  bool _checking = false;
  PinOutcome _outcome = PinOutcome.none;

  Future<void> _pause(Duration duration) async {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    await Future<void>.delayed(duration);
  }

  Future<void> _submit() async {
    setState(() => _checking = true);
    final ok = await _auth.unlockWithPin(_value);
    if (!mounted) return;
    if (ok) {
      setState(() => _outcome = PinOutcome.ok);
      await _pause(DunePinDots.okDuration);
      Get.offAllNamed(AppRoutes.home);
      return;
    }
    setState(() => _outcome = PinOutcome.wrong);
    await _pause(DunePinDots.wrongDuration);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _outcome = PinOutcome.none;
      _value = '';
      _error = _auth.isLockedOut
          ? null
          : 'PIN salah. Sisa @count percobaan.'.trParams({
              'count':
                  '${AppConstants.maxBiometricFailures - _auth.biometricFailureCount.value}',
            });
    });
    if (_auth.isLockedOut) {
      Get.offAllNamed(AppRoutes.biometricUnlock);
    }
  }

  Future<void> _forgotPin() async {
    // Konteks State berada di atas DuneScope, jadi tema dicek lewat pilihan.
    final dune = isDuneContext(context);
    final confirmed = dune
        ? await showDuneThemedSheet<bool>(
            context,
            title: 'Lupa PIN?'.tr,
            builder: (sheetContext) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Datamu tidak bisa dibuka tanpa PIN. Kamu hanya bisa menghapus semua data di ponsel ini dan memulai dari awal. Tindakan ini tidak dapat dibatalkan.'
                      .tr,
                  style: DuneText.body(
                    sheetContext,
                    size: 14,
                    color: DuneTokens.of(sheetContext).textSoft,
                  ),
                ),
                const SizedBox(height: 20),
                DuneHoldButton(
                  label: 'Tahan untuk menghapus semua data'.tr,
                  onConfirmed: () => Navigator.of(sheetContext).pop(true),
                  onAccessibleConfirm: () async {
                    final typed = await _confirmTyped();
                    if (typed == true && sheetContext.mounted) {
                      Navigator.of(sheetContext).pop(true);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DuneButton(
                  label: 'Batal'.tr,
                  kind: DuneButtonKind.ghost,
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                ),
              ],
            ),
          )
        : await _confirmTyped();
    if (confirmed != true || !mounted) return;
    try {
      await Get.find<LocalDataResetService>().resetAll();
      _auth.resetSessionState();
      if (mounted) Get.offAllNamed(AppRoutes.login);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal menghapus data. Coba lagi.'.tr);
    }
  }

  Future<bool?> _confirmTyped() async {
    if (isDuneContext(context)) {
      return showDuneTypedConfirm(
        context,
        title: 'Lupa PIN?'.tr,
        message:
            'Datamu tidak bisa dibuka tanpa PIN. Kamu hanya bisa menghapus semua data di ponsel ini dan memulai dari awal. Tindakan ini tidak dapat dibatalkan.'
                .tr,
        word: 'HAPUS'.tr,
        confirmLabel: 'Hapus semua data'.tr,
      );
    }
    final confirmation = TextEditingController();
    var canDelete = false;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialog(
          title: 'Lupa PIN?'.tr,
          message:
              'Datamu tidak bisa dibuka tanpa PIN. Kamu hanya bisa menghapus semua data di ponsel ini dan memulai dari awal. Tindakan ini tidak dapat dibatalkan.'
                  .tr,
          content: TextField(
            controller: confirmation,
            decoration: InputDecoration(
              labelText: 'Ketik @word untuk melanjutkan'.trParams({
                'word': 'HAPUS'.tr,
              }),
            ),
            onChanged: (value) =>
                setDialogState(() => canDelete = value == 'HAPUS'.tr),
          ),
          confirmLabel: 'Hapus semua data'.tr,
          confirmKind: AppButtonKind.danger,
          onCancel: () => Navigator.of(dialogContext).pop(false),
          onConfirm: canDelete
              ? () => Navigator.of(dialogContext).pop(true)
              : null,
        ),
      ),
    );
    confirmation.dispose();
    return confirmed;
  }

  void _onDigit(String digit) {
    if (_checking || _value.length >= _length) return;
    setState(() {
      _value += digit;
      _error = null;
    });
    if (_value.length == _length) _submit();
  }

  void _onDelete() {
    if (_checking || _value.isEmpty) return;
    setState(() => _value = _value.substring(0, _value.length - 1));
  }

  @override
  Widget build(BuildContext context) =>
      AuthModeSwitch(dune: _dune, classic: _classic);

  Widget _dune(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DunePinScreen(
      title: 'Masukkan PIN'.tr,
      titleTop: 178,
      dotsTop: 250,
      value: _value,
      length: _length,
      outcome: _outcome,
      error: _error,
      enabled: !_checking,
      onDigit: _onDigit,
      onDelete: _onDelete,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FutureBuilder<bool>(
            future: _auth.canUseBiometric(),
            builder: (context, snapshot) {
              if (snapshot.data != true) return const SizedBox(height: 44);
              return TextButton.icon(
                onPressed: () => Get.offAllNamed(AppRoutes.biometricUnlock),
                icon: Icon(
                  DuneIcons.sidikjari,
                  size: 20,
                  color: duneAuthLink(tokens),
                ),
                label: Text(
                  'Pakai sidik jari'.tr,
                  style: DuneText.body(
                    context,
                    size: 15,
                    weight: FontWeight.w600,
                    color: duneAuthLink(tokens),
                  ),
                ),
              );
            },
          ),
          TextButton(
            onPressed: _forgotPin,
            child: Text(
              'Lupa PIN?'.tr,
              style: DuneText.body(
                context,
                size: 13,
                weight: FontWeight.w400,
                color: tokens.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _classic(BuildContext context) {
    return AuthFrame(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Masukkan PIN kamu'.tr,
              textAlign: TextAlign.center,
              style: Skin.of(context).display(context, size: 26),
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
            TextButton(
              onPressed: _forgotPin,
              child: Text(
                'Lupa PIN?'.tr,
                style: Skin.of(
                  context,
                ).body(context, size: 13, color: Skin.of(context).mut),
              ),
            ),
            FutureBuilder<bool>(
              future: _auth.canUseBiometric(),
              builder: (context, snapshot) {
                if (snapshot.data != true) return const SizedBox.shrink();
                return TextButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.biometricUnlock),
                  child: Text(
                    'Pakai biometrik'.tr,
                    style: Skin.of(context).body(
                      context,
                      size: 13,
                      weight: FontWeight.w700,
                      color: Skin.of(context).ink,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
