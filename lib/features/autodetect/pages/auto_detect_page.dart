import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/skin.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/skin_card.dart';
import 'dune_auto_detect_view.dart';
import '../services/auto_detect_service.dart';
import '../services/auto_detect_settings.dart';
import '../../../core/widgets/app_switch.dart';

/// Auto-detect (Android): privasi, izin, pilihan app, dan mode simpan.
class AutoDetectPage extends StatefulWidget {
  const AutoDetectPage({super.key});

  @override
  State<AutoDetectPage> createState() => _AutoDetectPageState();
}

class _AutoDetectPageState extends State<AutoDetectPage>
    with WidgetsBindingObserver {
  /// Nama sumber persis seperti yang ditulis parser (dipakai juga oleh Kotlin
  /// untuk membaca sakelar mati).
  static const _apps = [
    'GoPay',
    'OVO',
    'DANA',
    'BCA mobile',
    'ShopeePay',
    'BRImo',
    'Jago',
    'LinkAja',
    "Livin' by Mandiri",
    'BNI Mobile',
    'BSI Mobile',
    'blu by BCA',
    'SeaBank',
    'Jenius',
  ];

  late final AutoDetectService _service = Get.find<AutoDetectService>();
  final AutoDetectSettings _settings = AutoDetectSettings();
  bool? _enabled;
  bool _saveAuto = false;
  Set<String> _off = const {};
  Map<String, int> _pending = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Map<String, Object?>? _diagnostics;

  /// Ringkasan catatan native dalam bahasa sehari-hari.
  String _diagnosticsText() {
    final d = _diagnostics;
    if (d == null) return 'Catatan tidak tersedia.'.tr;
    String when(Object? ms) {
      final value = ms is int ? ms : 0;
      if (value == 0) return 'belum pernah'.tr;
      final t = DateTime.fromMillisecondsSinceEpoch(value);
      String two(int n) => n.toString().padLeft(2, '0');
      return '${t.day}/${t.month} ${two(t.hour)}:${two(t.minute)}';
    }

    return [
      '${'Layanan terhubung terakhir'.tr}: ${when(d['connectedAt'])}',
      '${'Layanan terputus terakhir'.tr}: ${when(d['disconnectedAt'])}',
      '${'Notifikasi apa pun terakhir terlihat'.tr}: ${when(d['lastAnyAt'])}',
      '${'Notifikasi app yang dipantau terakhir'.tr}: ${when(d['lastMonitoredAt'])} (${d['lastMonitoredPackage'] ?? ''})',
      '${'Jumlah dari app dipantau'.tr}: ${d['monitoredCount'] ?? 0}',
      '${'Hasil terakhir'.tr}: ${d['lastOutcome'] ?? ''}',
      '${'Paket terbaru'.tr}: ${d['recentPackages'] ?? ''}',
    ].join('\n');
  }

  Future<void> _load() async {
    final enabled = await _service.isAccessEnabled();
    final saveAuto = await _settings.getSaveAuto();
    final diagnostics = await _service.diagnostics();
    final off = await _settings.getOffSources();
    final pending = await _service.pendingBySource();
    if (!mounted) return;
    setState(() {
      _off = off;
      _pending = pending;
      _diagnostics = diagnostics;
      _enabled = enabled;
      _saveAuto = saveAuto;
    });
  }

  Future<void> _toggleSource(String source, bool on) async {
    await _settings.setSourceEnabled(source, on);
    final off = await _settings.getOffSources();
    if (mounted) setState(() => _off = off);
  }

  @override
  Widget build(BuildContext context) => AppearanceBuilder(
    builder: (context, appearance) => appearance.isDune
        ? DuneScope(
            isDay: appearance == Appearance.duneDay,
            child: Builder(
              builder: (context) => DunePage(
                title: 'Deteksi otomatis'.tr,
                child: DuneAutoDetectView(
                  enabled: _enabled,
                  onMainSwitch: () => _service.openAccessSettings(),
                  apps: _apps,
                  off: _off,
                  pending: _pending,
                  onToggleSource: _toggleSource,
                  diagnostics: _diagnostics,
                  diagnosticsText: _diagnosticsText(),
                  saveAuto: _saveAuto,
                  onSaveAuto: (value) async {
                    await _settings.setSaveAuto(value);
                    if (mounted) setState(() => _saveAuto = value);
                  },
                  onOpenAccess: () => _service.openAccessSettings(),
                  onOpenAppDetails: () => _service.openAppDetails(),
                  onOpenBattery: () => _service.openBatterySettings(),
                ),
              ),
            ),
          )
        : Scaffold(
            backgroundColor: AppColors.paper,
            body: SafeArea(
              child: Column(
                children: [
                  AppTitleBar(title: 'Deteksi otomatis'.tr),
                  Expanded(child: _list(context)),
                ],
              ),
            ),
          ),
  );

  Widget _appRow(BuildContext context, String app) {
    final skin = Skin.of(context);
    final on = !_off.contains(app);
    final waiting = _pending[app] ?? 0;
    final note = !on
        ? 'Dimatikan'.tr
        : waiting == 0
        ? 'Belum ada draf'.tr
        : waiting == 1
        ? '1 draf menunggu'.tr
        : '@count draf menunggu'.trParams({'count': '$waiting'});
    return MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app,
                    style: skin.body(
                      context,
                      size: 13,
                      weight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    note,
                    key: Key('source-note-$app'),
                    style: skin.body(
                      context,
                      size: 11.5,
                      color: waiting > 0 && on ? skin.accent : skin.mut,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AppSwitch(
            key: Key('source-switch-$app'),
            value: on,
            onChanged: (value) => _toggleSource(app, value),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      children: [
        _Card(
          title: 'Yang kami baca'.tr,
          body:
              'Notifikasi pembayaran dari aplikasi yang kamu pilih. Kode OTP, promo, dan teks notifikasi mentah tidak pernah disimpan.'
                  .tr,
        ),
        _Card(
          title: 'Akses notifikasi'.tr,
          body: _enabled == null
              ? 'Memeriksa…'.tr
              : (_enabled!
                    ? 'Aktif'.tr
                    : 'Nonaktif. Jika tombolnya abu-abu (Android 13+), buka Info aplikasi, ketuk ⋮ > "Izinkan pengaturan terbatas", lalu kembali dan aktifkan.'
                          .tr),
          footer: Column(
            children: [
              AppButton(
                label: 'Buka akses notifikasi'.tr,
                onPressed: () async {
                  await _service.openAccessSettings();
                },
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Buka info aplikasi'.tr,
                kind: AppButtonKind.outline,
                onPressed: () => _service.openAppDetails(),
              ),
            ],
          ),
        ),
        _Card(title: 'Diagnostik'.tr, body: _diagnosticsText()),
        _Card(
          title: 'Aplikasi yang dipantau'.tr,
          body:
              'Matikan aplikasi yang tidak ingin dibaca. Pembayaran dari aplikasi yang dimatikan tidak jadi draf.'
                  .tr,
          child: Column(
            children: [
              const SizedBox(height: 6),
              for (final app in _apps) _appRow(context, app),
            ],
          ),
        ),
        _Card(
          title: 'Simpan otomatis'.tr,
          body: _saveAuto
              ? 'Aktif: pembayaran yang terdeteksi langsung dicatat ke kategori Lainnya. Ubah kategorinya nanti di Transaksi.'
                    .tr
              : 'Nonaktif: pembayaran yang terdeteksi menunggu di Draf.'.tr,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Simpan otomatis'.tr,
                  style: Skin.of(context).body(context),
                ),
              ),
              AppSwitch(
                key: const Key('save-auto-switch'),
                value: _saveAuto,
                onChanged: (value) async {
                  await _settings.setSaveAuto(value);
                  if (mounted) setState(() => _saveAuto = value);
                },
              ),
            ],
          ),
        ),
        _Card(
          title: 'Mode senyap'.tr,
          body:
              'Tanpa pop-up saat kamu memakai aplikasi lain. Draf menunggu di Beranda.'
                  .tr,
        ),
        _Card(
          title: 'Baterai'.tr,
          footer: AppButton(
            label: 'Buka pengaturan baterai'.tr,
            kind: AppButtonKind.outline,
            onPressed: () => _service.openBatterySettings(),
          ),
          body:
              'Atur penggunaan baterai Tally ke Tidak dibatasi agar Android tidak menghentikan deteksi.'
                  .tr,
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.body,
    this.footer,
    this.child,
  });

  final String title;
  final String body;
  final Widget? footer;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SkinCard(
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: skin.body(context, size: 13, weight: FontWeight.w700),
              ),
              if (body.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  body,
                  style: skin.body(context, size: 12, color: skin.ink2),
                ),
              ],
              ?child,
              if (footer != null) ...[const SizedBox(height: 12), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
