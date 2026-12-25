import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/constant/payment_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import 'dune_provider_ring.dart';

/// Lingkaran logo aplikasi atau bank. Tanpa berkas logo, tampil huruf awal di
/// atas cakram.
class ProviderLogo extends StatelessWidget {
  const ProviderLogo({
    super.key,
    required this.name,
    this.asset,
    this.size = 44,
    this.selected = false,
  });

  final String name;
  final String? asset;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final ring = selected ? skin.ink : skin.line;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final fallback = Center(
      child: Text(
        initial,
        // Cakram putih di kedua tema, jadi hurufnya selalu gelap.
        style: skin.display(context, size: size * 0.42, color: AppColors.ink),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: ring, width: selected ? 3 : 1),
      ),
      child: ClipOval(
        child: asset == null
            ? fallback
            : Image.asset(
                asset!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

/// Pilihan aplikasi atau bank untuk metode e-wallet dan transfer: lingkaran
/// logo, ketuk lagi untuk melepas, dan "Lainnya" untuk nama ketikan sendiri.
class PaymentProviderPicker extends StatelessWidget {
  const PaymentProviderPicker({
    super.key,
    required this.method,
    required this.selected,
    required this.onSelect,
  });

  final PaymentMethod method;

  /// Kunci penyedia atau nama ketikan sendiri; `null` bila belum dipilih.
  final String? selected;

  /// Dipanggil dengan kunci/nama baru, atau `null` untuk melepas pilihan.
  final ValueChanged<String?> onSelect;

  /// Isian nama bebas, paling banyak 18 huruf. Dune memakai lembar kaca, klasik
  /// dialog biasa.
  static Future<String?> askName(
    BuildContext context, {
    required PaymentMethod method,
    required String? selected,
  }) async {
    final initial = PaymentProvider.byKey(selected) == null ? selected : null;
    final title = method == PaymentMethod.eWallet
        ? 'Nama e-wallet'.tr
        : 'Nama bank'.tr;
    final String? value;
    if (DuneTokens.maybeOf(context) != null) {
      value = await showDuneSheet<String>(
        context,
        title: title,
        builder: (_) => _NameField(
          initial: initial,
          builder: (sheetContext, field) {
            final tokens = DuneTokens.of(sheetContext);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('provider-custom-field'),
                  controller: field,
                  autofocus: true,
                  maxLength: 18,
                  textCapitalization: TextCapitalization.words,
                  cursorColor: tokens.accent,
                  style: DuneText.body(sheetContext, size: 16),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Bank Kampus'.tr,
                    hintStyle: DuneText.body(
                      sheetContext,
                      size: 16,
                      color: tokens.textMuted,
                    ),
                    counterStyle: DuneText.body(
                      sheetContext,
                      size: 12,
                      color: tokens.textMuted,
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: tokens.controlRim),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: tokens.accent),
                    ),
                  ),
                  onSubmitted: (v) => Navigator.of(sheetContext).pop(v),
                ),
                const SizedBox(height: 16),
                DuneButton(
                  label: 'Pakai'.tr,
                  onPressed: () => Navigator.of(sheetContext).pop(field.text),
                ),
              ],
            );
          },
        ),
      );
    } else {
      value = await showDialog<String>(
        context: Navigator.of(context, rootNavigator: true).context,
        builder: (_) => _NameField(
          initial: initial,
          builder: (dialogContext, field) => AlertDialog(
            title: Text(title),
            content: TextField(
              key: const Key('provider-custom-field'),
              controller: field,
              autofocus: true,
              maxLength: 18,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(hintText: 'Contoh: Bank Kampus'.tr),
              onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('Batal'.tr),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(field.text),
                child: Text('Pakai'.tr),
              ),
            ],
          ),
        ),
      );
    }
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _askCustom(BuildContext context) async {
    final name = await askName(context, method: method, selected: selected);
    if (name != null) onSelect(name);
  }

  @override
  Widget build(BuildContext context) {
    final shown = PaymentProvider.shown(method);
    final custom = selected != null && PaymentProvider.byKey(selected) == null
        ? selected
        : null;
    if (DuneTokens.maybeOf(context) != null) {
      return DuneProviderRing(
        providers: shown,
        selected: selected,
        customName: custom,
        onSelect: onSelect,
        onOther: () => _askCustom(context),
      );
    }
    Widget item({
      required String label,
      required Widget logo,
      required bool isSelected,
      required VoidCallback onTap,
    }) => Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              logo,
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Skin.of(context).body(
                  context,
                  size: 11,
                  weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final provider in shown)
          item(
            label: provider.name,
            isSelected: selected == provider.key,
            logo: ProviderLogo(
              name: provider.name,
              asset: provider.logoAsset,
              selected: selected == provider.key,
            ),
            onTap: () =>
                onSelect(selected == provider.key ? null : provider.key),
          ),
        if (custom != null)
          item(
            label: custom,
            isSelected: true,
            logo: ProviderLogo(name: custom, selected: true),
            onTap: () => onSelect(null),
          ),
        item(
          label: 'Lainnya'.tr,
          isSelected: false,
          logo: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Skin.of(context).line),
            ),
            child: Icon(
              LucideIcons.plus,
              size: 18,
              color: Skin.of(context).ink,
            ),
          ),
          onTap: () => _askCustom(context),
        ),
      ],
    );
  }
}

/// Memegang isian nama sampai lembar atau dialognya benar-benar hilang.
/// Membuangnya begitu pilihan kembali membuat galat saat lembar masih memudar.
class _NameField extends StatefulWidget {
  const _NameField({required this.initial, required this.builder});

  final String? initial;
  final Widget Function(BuildContext, TextEditingController) builder;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final _field = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _field);
}
