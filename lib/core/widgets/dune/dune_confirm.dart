import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/appearance_service.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import 'dune_button.dart';
import 'dune_sheet.dart';

/// Apakah lapisan yang dibuka dari [context] harus bergaya Dune. Konteks State
/// halaman sering berada di atas [DuneScope], jadi tema dipilih juga dari
/// pilihan tampilan, bukan hanya dari konteks.
bool isDuneContext(BuildContext context) =>
    DuneTokens.maybeOf(context) != null ||
    (Get.isRegistered<AppearanceService>() &&
        Get.find<AppearanceService>().current.isDune);

/// Lembar bawah Dune berjudul [title] yang temanya dipasang sendiri, jadi aman
/// dibuka dari konteks mana pun.
Future<T?> showDuneThemedSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  // Konteks yang sudah Dune memberi temanya; selain itu ikut pilihan tampilan.
  final inherited = DuneTokens.maybeOf(context) != null
      ? Theme.of(context)
      : null;
  final isDay =
      Get.isRegistered<AppearanceService>() &&
      Get.find<AppearanceService>().current == Appearance.duneDay;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xA6100A06),
    builder: (sheetContext) => Theme(
      data: inherited ?? (isDay ? DuneTheme.day : DuneTheme.night),
      child: Builder(
        builder: (context) => Padding(
          // Naik bersama keyboard.
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: DuneSheetSurface(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: DuneText.title(context, size: 22),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Builder(builder: builder),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Konfirmasi ya/tidak gaya Dune (pengganti dialog bawaan). True hanya bila
/// tombol aksi ditekan.
Future<bool> showDuneConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
  String? cancelLabel,
}) async {
  final result = await showDuneThemedSheet<bool>(
    context,
    title: title,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          style: DuneText.body(
            sheetContext,
            size: 14,
            color: DuneTokens.of(sheetContext).textSoft,
          ),
        ),
        const SizedBox(height: 20),
        DuneButton(
          label: confirmLabel,
          kind: danger ? DuneButtonKind.danger : DuneButtonKind.primary,
          onPressed: () => Navigator.of(sheetContext).pop(true),
        ),
        const SizedBox(height: 10),
        DuneButton(
          label: cancelLabel ?? 'Batal'.tr,
          kind: DuneButtonKind.ghost,
          onPressed: () => Navigator.of(sheetContext).pop(false),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Konfirmasi dengan mengetik [word] (mis. HAPUS). Tombol aksi baru menyala
/// setelah kata itu tepat.
Future<bool?> showDuneTypedConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String word,
  required String confirmLabel,
}) => showDuneThemedSheet<bool>(
  context,
  title: title,
  isDismissible: false,
  builder: (_) => _TypedConfirmBody(
    message: message,
    word: word,
    confirmLabel: confirmLabel,
  ),
);

class _TypedConfirmBody extends StatefulWidget {
  const _TypedConfirmBody({
    required this.message,
    required this.word,
    required this.confirmLabel,
  });

  final String message;
  final String word;
  final String confirmLabel;

  @override
  State<_TypedConfirmBody> createState() => _TypedConfirmBodyState();
}

class _TypedConfirmBodyState extends State<_TypedConfirmBody> {
  final _controller = TextEditingController();
  bool _ready = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.message,
          style: DuneText.body(context, size: 14, color: tokens.textSoft),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          autofocus: true,
          style: DuneText.body(context, size: 18, weight: FontWeight.w600),
          cursorColor: tokens.accent,
          onChanged: (value) => setState(() => _ready = value == widget.word),
          decoration: InputDecoration(
            labelText: 'Ketik @word untuk melanjutkan'.trParams({
              'word': widget.word,
            }),
            filled: false,
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: tokens.controlRim),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: tokens.accent, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 20),
        DuneButton(
          label: widget.confirmLabel,
          kind: DuneButtonKind.danger,
          onPressed: _ready ? () => Navigator.of(context).pop(true) : null,
        ),
        const SizedBox(height: 10),
        DuneButton(
          label: 'Batal'.tr,
          kind: DuneButtonKind.ghost,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
