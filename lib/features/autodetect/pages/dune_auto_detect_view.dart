import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_surface.dart';

/// Warna ubin dan inisial untuk tiap aplikasi pembayaran. Warna merek
/// pendekatan; tulisan di atasnya selalu putih tebal.
class _AppTile {
  const _AppTile(this.initials, this.color);

  final String initials;
  final Color color;

  static _AppTile of(String app) => switch (app) {
    'GoPay' => const _AppTile('Go', Color(0xFF00875F)),
    'OVO' => const _AppTile('OV', Color(0xFF4B2A8E)),
    'DANA' => const _AppTile('DA', Color(0xFF118EEA)),
    'BCA mobile' => const _AppTile('BC', Color(0xFF0B63B0)),
    'ShopeePay' => const _AppTile('Sh', Color(0xFFE23E1F)),
    'BRImo' => const _AppTile('BR', Color(0xFF00529C)),
    'Jago' => const _AppTile('Ja', Color(0xFFE08A00)),
    'LinkAja' => const _AppTile('Li', Color(0xFFD62027)),
    "Livin' by Mandiri" => const _AppTile('Lv', Color(0xFF1B4F8F)),
    'BNI Mobile' => const _AppTile('BN', Color(0xFF007C7A)),
    'BSI Mobile' => const _AppTile('BS', Color(0xFF008F7A)),
    'blu by BCA' => const _AppTile('bl', Color(0xFF0079C1)),
    'SeaBank' => const _AppTile('Se', Color(0xFFE8602C)),
    'Jenius' => const _AppTile('Je', Color(0xFF0092C9)),
    _ => _AppTile(
      app.length < 2 ? app : app.substring(0, 2),
      const Color(0xFF6B5240),
    ),
  };
}

/// Isi halaman Deteksi otomatis untuk tema Dune: sakelar utama, daftar app
/// dengan ubin berwarna dan sakelar kaca, diagnostik tiga baris, lalu sisa
/// pengaturan (simpan otomatis, mode senyap, tombol ke pengaturan Android).
class DuneAutoDetectView extends StatelessWidget {
  const DuneAutoDetectView({
    super.key,
    required this.enabled,
    required this.onMainSwitch,
    required this.apps,
    required this.off,
    required this.pending,
    required this.onToggleSource,
    required this.diagnostics,
    required this.diagnosticsText,
    required this.saveAuto,
    required this.onSaveAuto,
    required this.onOpenAccess,
    required this.onOpenAppDetails,
    required this.onOpenBattery,
  });

  /// null: masih diperiksa.
  final bool? enabled;

  /// Akses notifikasi hanya bisa diberi lewat pengaturan Android, jadi
  /// sakelar utama membuka pengaturan itu.
  final VoidCallback onMainSwitch;
  final List<String> apps;
  final Set<String> off;
  final Map<String, int> pending;
  final void Function(String app, bool on) onToggleSource;
  final Map<String, Object?>? diagnostics;
  final String diagnosticsText;
  final bool saveAuto;
  final ValueChanged<bool> onSaveAuto;
  final VoidCallback onOpenAccess;
  final VoidCallback onOpenAppDetails;
  final VoidCallback onOpenBattery;

  String _time(Object? ms) {
    final value = ms is int ? ms : 0;
    if (value == 0) return '';
    final t = DateTime.fromMillisecondsSinceEpoch(value);
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}.${two(t.minute)}';
  }

  String _listener() {
    final d = diagnostics;
    if (d == null) return 'Tidak diketahui'.tr;
    final connected = d['connectedAt'];
    final disconnected = d['disconnectedAt'];
    final c = connected is int ? connected : 0;
    final x = disconnected is int ? disconnected : 0;
    if (c == 0 && x == 0) return 'Belum terhubung'.tr;
    if (c >= x) {
      return 'Terhubung, @time'.trParams({'time': _time(connected)});
    }
    return 'Terputus'.tr;
  }

  String _battery() {
    final exempt = diagnostics?['batteryExempt'];
    if (exempt is bool) {
      return exempt ? 'Dikecualikan'.tr : 'Dibatasi'.tr;
    }
    return 'Periksa'.tr;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final on = enabled == true;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final muted = DuneText.body(
      context,
      size: 14,
      weight: FontWeight.w400,
      height: 22 / 14,
      color: tokens.textMuted,
    );
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottom),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      enabled == null
                          ? 'Memeriksa…'.tr
                          : on
                          ? 'Aktif'.tr
                          : 'Nonaktif'.tr,
                      style: DuneText.title(context, size: 27).copyWith(
                        height: 42 / 27,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      on
                          ? 'Pembayaran masuk ke Draf tanpa perlu membuka app'.tr
                          : 'Izinkan akses notifikasi supaya pembayaran bisa masuk ke Draf'
                                .tr,
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w400,
                        height: 21 / 14,
                        color: tokens.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: AppSwitch(
                  key: const Key('main-switch'),
                  value: on,
                  onChanged: (_) => onMainSwitch(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (enabled == false) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Text(
              'Jika tombolnya abu-abu (Android 13+), buka Info aplikasi, ketuk ⋮ > "Izinkan pengaturan terbatas", lalu kembali dan aktifkan.'
                  .tr,
              style: DuneText.body(
                context,
                size: 13,
                weight: FontWeight.w400,
                color: tokens.textMuted,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: DuneButton(
                  label: 'Buka akses notifikasi'.tr,
                  onPressed: onOpenAccess,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DuneButton(
                  label: 'Buka info aplikasi'.tr,
                  kind: DuneButtonKind.ghost,
                  onPressed: onOpenAppDetails,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],
        _AppsPanel(
          apps: apps,
          off: off,
          pending: pending,
          onToggleSource: onToggleSource,
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 53,
          child: Padding(
            padding: const EdgeInsets.only(left: 8, top: 14),
            child: Semantics(
              header: true,
              child: Text(
                'Diagnostik'.tr,
                style: DuneText.title(context, size: 16),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: [
              _Fact(
                label: 'Akses notifikasi'.tr,
                value: enabled == null
                    ? 'Memeriksa…'.tr
                    : on
                    ? 'Diizinkan'.tr
                    : 'Belum diizinkan'.tr,
                tokens: tokens,
                first: true,
              ),
              _Fact(
                label: 'Pendengar'.tr,
                value: _listener(),
                tokens: tokens,
              ),
              _Fact(
                label: 'Penghemat baterai'.tr,
                value: _battery(),
                tokens: tokens,
                onTap: onOpenBattery,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'Isi notifikasi hanya dibaca di ponsel ini dan tidak dikirim ke mana pun.'
                .tr,
            style: muted,
          ),
        ),
        const SizedBox(height: 22),
        DunePanel(
          radius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Simpan otomatis'.tr,
                      style: DuneText.body(
                        context,
                        size: 15,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AppSwitch(
                    key: const Key('save-auto-switch'),
                    value: saveAuto,
                    onChanged: onSaveAuto,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                saveAuto
                    ? 'Aktif: pembayaran yang terdeteksi langsung dicatat ke kategori Lainnya. Ubah kategorinya nanti di Transaksi.'
                          .tr
                    : 'Nonaktif: pembayaran yang terdeteksi menunggu di Draf.'.tr,
                style: DuneText.body(
                  context,
                  size: 12.5,
                  weight: FontWeight.w400,
                  height: 1.4,
                  color: tokens.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Mode senyap'.tr,
                style: DuneText.body(
                  context,
                  size: 15,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tanpa pop-up saat kamu memakai aplikasi lain. Draf menunggu di Beranda.'
                    .tr,
                style: DuneText.body(
                  context,
                  size: 12.5,
                  weight: FontWeight.w400,
                  height: 1.4,
                  color: tokens.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              DuneButton(
                label: 'Buka pengaturan baterai'.tr,
                kind: DuneButtonKind.ghost,
                onPressed: onOpenBattery,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Details(text: diagnosticsText),
      ],
    );
  }
}

/// Daftar app: lima pertama tampil, sisanya dibuka dengan satu ketukan.
class _AppsPanel extends StatefulWidget {
  const _AppsPanel({
    required this.apps,
    required this.off,
    required this.pending,
    required this.onToggleSource,
  });

  final List<String> apps;
  final Set<String> off;
  final Map<String, int> pending;
  final void Function(String app, bool on) onToggleSource;

  @override
  State<_AppsPanel> createState() => _AppsPanelState();
}

class _AppsPanelState extends State<_AppsPanel> {
  static const _shown = 5;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final apps = widget.apps;
    final visible = _all ? apps : apps.take(_shown).toList();
    final hidden = apps.length - _shown;
    return DunePanel(
      radius: 24,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: 67),
                child: SizedBox(
                  height: 1,
                  child: ColoredBox(color: tokens.hairline),
                ),
              ),
            _AppRow(
              app: visible[i],
              on: !widget.off.contains(visible[i]),
              waiting: widget.pending[visible[i]] ?? 0,
              onToggle: (v) => widget.onToggleSource(visible[i], v),
            ),
          ],
          if (hidden > 0) ...[
            SizedBox(
              height: 1,
              child: ColoredBox(color: tokens.hairline),
            ),
            Semantics(
              button: true,
              expanded: _all,
              child: DunePress(
                onTap: () => setState(() => _all = !_all),
                child: SizedBox(
                  height: 48,
                  child: Center(
                    child: Text(
                      _all
                          ? 'Tampilkan lebih sedikit'.tr
                          : 'Tampilkan @count app lainnya'.trParams({
                              'count': '$hidden',
                            }),
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w600,
                        color: tokens.accent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AppRow extends StatelessWidget {
  const _AppRow({
    required this.app,
    required this.on,
    required this.waiting,
    required this.onToggle,
  });

  final String app;
  final bool on;
  final int waiting;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final tile = _AppTile.of(app);
    final note = !on
        ? 'Dimatikan'.tr
        : waiting == 0
        ? 'Belum ada draf'.tr
        : waiting == 1
        ? '1 draf menunggu'.tr
        : '@count draf menunggu'.trParams({'count': '$waiting'});
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 66),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: tile.color,
                ),
                child: Text(
                  tile.initials,
                  style: DuneText.body(
                    context,
                    size: 12,
                    weight: FontWeight.w800,
                    height: 1,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 15,
                        weight: FontWeight.w600,
                        height: 23 / 15,
                      ),
                    ),
                    Text(
                      note,
                      key: Key('source-note-$app'),
                      style: DuneText.body(
                        context,
                        size: 12.5,
                        weight: FontWeight.w400,
                        height: 19 / 12.5,
                        color: waiting > 0 && on
                            ? tokens.accent
                            : tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              AppSwitch(
                key: Key('source-switch-$app'),
                value: on,
                onChanged: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    required this.tokens,
    this.first = false,
    this.onTap,
  });

  final String label;
  final String value;
  final DuneTokens tokens;
  final bool first;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: tokens.hairline)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: first ? 44 : 45),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: DuneText.body(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  height: 22 / 14,
                  color: tokens.textMuted,
                ),
              ),
            ),
            Text(
              value,
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w600,
                height: 22 / 14,
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return Semantics(container: true, child: row);
    return Semantics(
      button: true,
      child: DunePress(onTap: onTap, child: row),
    );
  }
}

/// Catatan teknis dari layanan, dilipat supaya halaman tetap tenang.
class _Details extends StatefulWidget {
  const _Details({required this.text});

  final String text;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _open,
            child: DunePress(
              onTap: () => setState(() => _open = !_open),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Catatan teknis'.tr,
                        style: DuneText.body(
                          context,
                          size: 14,
                          weight: FontWeight.w600,
                          color: tokens.textSoft,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.25 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        DuneIcons.kanan,
                        color: tokens.textMuted,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SelectableText(
                widget.text,
                style: DuneText.body(
                  context,
                  size: 12.5,
                  weight: FontWeight.w400,
                  height: 1.5,
                  color: tokens.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
