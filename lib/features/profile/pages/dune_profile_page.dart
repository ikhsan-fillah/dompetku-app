import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/services/app_version.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/services/data_refresh_service.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/display_name.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../controllers/profile_controller.dart';
import '../widgets/dune_cover.dart';
import '../widgets/reset_data_dialog.dart';
import '../../../core/widgets/app_switch.dart';

/// Profil tema Dune: sampul yang bisa digeser, nama besar, lalu menu yang sama
/// dengan ProfilePage klasik.
class DuneProfilePage extends StatefulWidget {
  const DuneProfilePage({super.key});

  @override
  State<DuneProfilePage> createState() => _DuneProfilePageState();
}

class _DuneProfilePageState extends State<DuneProfilePage> {
  final _controller = Get.find<ProfileController>();
  Worker? _refreshWorker;

  @override
  void initState() {
    super.initState();
    _controller.loadTransactionCount();
    if (Get.isRegistered<DataRefreshService>()) {
      _refreshWorker = ever<int>(
        Get.find<DataRefreshService>().version,
        (_) => _controller.loadTransactionCount(),
      );
    }
  }

  @override
  void dispose() {
    _refreshWorker?.dispose();
    super.dispose();
  }

  static const _languages = {
    AppLanguage.indonesian: 'Indonesia',
    AppLanguage.english: 'English',
  };

  static String _clock(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}.'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  Future<void> _editName() async {
    final name = await showDuneSheet<String>(
      context,
      title: 'Ubah nama tampilan'.tr,
      builder: (_) => _NameForm(initial: _controller.displayName.value),
    );
    if (name != null) await _controller.setDisplayName(name);
  }

  Future<void> _pickLanguage() async {
    final code = await showDuneSheet<String>(
      context,
      title: 'Bahasa'.tr,
      builder: (context) => Column(
        children: [
          for (final (i, code) in AppLanguage.options.indexed)
            DuneRow(
              first: i == 0,
              title: _languages[code]!,
              trailing: code == _controller.language.value
                  ? Icon(
                      DuneIcons.centang,
                      size: 20,
                      color: DuneTokens.of(context).accent,
                    )
                  : null,
              onTap: () => Navigator.of(context).pop(code),
            ),
        ],
      ),
    );
    if (code != null && code != _controller.language.value) {
      await _controller.setLanguage(code);
    }
  }

  Future<void> _pickReminderTime() async {
    final current = _controller.dailyReminderMinutes.value;
    final picked = await showDuneSheet<int>(
      context,
      title: 'Jam pengingat'.tr,
      builder: (context) => _ReminderTimeBody(initial: current),
    );
    if (picked != null && picked != current) {
      await _controller.setDailyReminderMinutes(picked);
    }
  }

  static Widget _link(
    IconData icon,
    String title,
    String subtitle,
    String route, {
    bool first = false,
  }) => DuneRow.link(
    icon: icon,
    title: title,
    subtitle: subtitle,
    first: first,
    onTap: () => Get.toNamed(route),
  );

  Widget _toggle({
    required IconData icon,
    required String title,
    required String Function() subtitle,
    required RxBool value,
    required ValueChanged<bool> onChanged,
    Widget Function()? extra,
  }) => Obx(
    () => DuneRow(
      padding: const EdgeInsets.fromLTRB(18, 9, 14, 9),
      leading: Icon(icon, size: 23, color: DuneTokens.of(context).accent),
      title: title,
      subtitle: subtitle(),
      onTap: () => onChanged(!value.value),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (extra != null && value.value)
            Flexible(
              child: FittedBox(fit: BoxFit.scaleDown, child: extra()),
            ),
          AppSwitch(value: value.value, onChanged: onChanged),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 130),
        children: [
          _Cover(controller: _controller, onEditName: _editName),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DunePanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _link(
                        DuneIcons.kategori,
                        'Kategori'.tr,
                        'Ikon, warna, urutan, favorit'.tr,
                        AppRoutes.categories,
                        first: true,
                      ),
                      _link(
                        DuneIcons.laporan,
                        'Laporan'.tr,
                        'Perbandingan & insight'.tr,
                        AppRoutes.report,
                      ),
                      _link(
                        DuneIcons.tabungan,
                        'Tabungan'.tr,
                        'Tujuan, target, dan setoran'.tr,
                        AppRoutes.goals,
                      ),
                      _link(
                        DuneIcons.berulang,
                        'Transaksi berulang'.tr,
                        'Tagihan dan langganan berulang'.tr,
                        AppRoutes.recurring,
                      ),
                      _link(
                        DuneIcons.rekap,
                        'Rekap'.tr,
                        'Putar ulang bulan atau tahun mana pun'.tr,
                        AppRoutes.recaps,
                      ),
                      _link(
                        DuneIcons.medali,
                        'Medali'.tr,
                        'Penanda kebiasaan baik yang sudah kamu raih'.tr,
                        AppRoutes.medals,
                      ),
                      _link(
                        DuneIcons.kalender,
                        'Kalender'.tr,
                        'Hari tercatat, runtun, dan tandai hari kosong'.tr,
                        AppRoutes.calendar,
                      ),
                      _link(
                        DuneIcons.deteksi,
                        'Deteksi otomatis'.tr,
                        'Baca notifikasi pembayaran (Android)'.tr,
                        AppRoutes.autoDetect,
                      ),
                      _link(
                        DuneIcons.draf,
                        'Draf'.tr,
                        'Terdeteksi dari notifikasi pembayaran'.tr,
                        AppRoutes.drafts,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
                  child: DuneSectionTitle('Tampilan & data'.tr),
                ),
                DunePanel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      AppearanceBuilder(
                        builder: (context, appearance) => _link(
                          DuneIcons.tema,
                          'Tema'.tr,
                          appearance.label.tr,
                          AppRoutes.theme,
                          first: true,
                        ),
                      ),
                      Obx(
                        () => DuneRow.link(
                          icon: DuneIcons.setelan,
                          title: 'Bahasa'.tr,
                          subtitle: _languages[_controller.language.value],
                          onTap: _pickLanguage,
                        ),
                      ),
                      _toggle(
                        icon: DuneIcons.jam,
                        title: 'Pengingat harian'.tr,
                        subtitle: () => _controller.dailyReminder.value
                            ? 'Pukul @time bila hari itu belum ada catatan'
                                  .trParams({
                                    'time': _clock(
                                      _controller.dailyReminderMinutes.value,
                                    ),
                                  })
                            : 'Mati'.tr,
                        value: _controller.dailyReminder,
                        onChanged: _controller.setDailyReminder,
                        extra: () => DuneChip(
                          label: _clock(_controller.dailyReminderMinutes.value),
                          onTap: _pickReminderTime,
                        ),
                      ),
                      _toggle(
                        icon: DuneIcons.dompet,
                        title: 'Sembunyikan nominal di widget'.tr,
                        subtitle: () =>
                            'Widget layar utama menampilkan Rp ••••'.tr,
                        value: _controller.widgetHideAmounts,
                        onChanged: _controller.setWidgetHideAmounts,
                      ),
                      _toggle(
                        icon: DuneIcons.notif,
                        title: 'Notifikasi draf'.tr,
                        subtitle: () =>
                            'Kabari pembayaran terdeteksi, angka di ikon app'
                                .tr,
                        value: _controller.draftNotifications,
                        onChanged: _controller.setDraftNotifications,
                      ),
                      _link(
                        DuneIcons.cadangan,
                        'Cadangan data'.tr,
                        'Cadangkan, pulihkan, ekspor Excel'.tr,
                        AppRoutes.backup,
                      ),
                      Obx(() {
                        final busy = _controller.resettingData.value;
                        return DuneRow(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 13,
                          ),
                          leading: Icon(
                            DuneIcons.hapus,
                            size: 23,
                            color: tokens.danger,
                          ),
                          title: 'Hapus semua data'.tr,
                          titleColor: tokens.danger,
                          subtitle: 'Tidak dapat dibatalkan'.tr,
                          trailing: busy
                              ? SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: tokens.danger,
                                  ),
                                )
                              : null,
                          onTap: busy
                              ? null
                              : () => confirmResetAllData(context, _controller),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Tally @version · tanpa akun · tanpa cloud'.trParams({
                    'version': AppVersion.name,
                  }),
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 12,
                    color: tokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.controller, required this.onEditName});

  final ProfileController controller;
  final VoidCallback onEditName;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Stack(
      children: [
        const DuneCoverCarousel(),
        Positioned(
          left: 24,
          right: 16,
          bottom: 6,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Obx(() {
                  final count = controller.transactionCount.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        button: true,
                        label: 'Ubah nama tampilan'.tr,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onEditName,
                          child: Row(
                            children: [
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    controller.greetingName,
                                    maxLines: 1,
                                    style: DuneText.amount(
                                      context,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Icon(
                                DuneIcons.ubah,
                                size: 20,
                                color: tokens.textSoft,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        count == null
                            ? ''
                            : count == 1
                            ? '1 transaksi tercatat'.tr
                            : '@count transaksi tercatat'.trParams({
                                'count': '$count',
                              }),
                        style: DuneText.body(context, color: tokens.textSoft),
                      ),
                      if (controller.sinceLabel case final since?)
                        Text(
                          since,
                          key: const Key('profile-since'),
                          style: DuneText.body(
                            context,
                            size: 12.5,
                            color: tokens.textMuted,
                          ),
                        ),
                    ],
                  );
                }),
              ),
              const SizedBox(width: 12),
              Padding(
                // Di atas penanda urutan sampul.
                padding: const EdgeInsets.only(bottom: 26),
                child: DuneIconButton(
                  icon: DuneIcons.galeri,
                  label: 'Ganti sampul profil'.tr,
                  onPressed: () => Get.toNamed(AppRoutes.profileCover),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NameForm extends StatefulWidget {
  const _NameForm({required this.initial});

  final String initial;

  @override
  State<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<_NameForm> {
  late final _field = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_field.text);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _field,
        autofocus: true,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          LengthLimitingTextInputFormatter(DisplayName.maxLength),
        ],
        onSubmitted: (_) => _save(),
        style: DuneText.body(context, size: 17, weight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: DisplayName.fallback,
          helperText: 'Kosongkan untuk memakai "Friend"'.tr,
        ),
      ),
      const SizedBox(height: 16),
      DuneButton(label: 'Simpan nama'.tr, onPressed: _save),
    ],
  );
}

/// Isi lembar jam pengingat: tiga pilihan cepat, kolom jam : menit, Simpan.
/// Isiannya sama dengan lembar di Profil klasik.
class _ReminderTimeBody extends StatefulWidget {
  const _ReminderTimeBody({required this.initial});

  final int initial;

  @override
  State<_ReminderTimeBody> createState() => _ReminderTimeBodyState();
}

class _ReminderTimeBodyState extends State<_ReminderTimeBody> {
  static const _quick = [19 * 60, 20 * 60, 21 * 60];

  late final _hour = TextEditingController(
    text: (widget.initial ~/ 60).toString().padLeft(2, '0'),
  );
  late final _minute = TextEditingController(
    text: (widget.initial % 60).toString().padLeft(2, '0'),
  );

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  int? get _value {
    final h = int.tryParse(_hour.text);
    final m = int.tryParse(_minute.text);
    if (h == null || m == null || h > 23 || m > 59) return null;
    return h * 60 + m;
  }

  void _setQuick(int minutes) => setState(() {
    _hour.text = (minutes ~/ 60).toString().padLeft(2, '0');
    _minute.text = (minutes % 60).toString().padLeft(2, '0');
  });

  static String _clock(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}.'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final value = _value;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );
    Widget field(Key key, TextEditingController controller, String hint) =>
        SizedBox(
          width: 80,
          child: TextField(
            key: key,
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 2,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            style: DuneText.amount(context, size: 26),
            decoration: InputDecoration(
              counterText: '',
              hintText: hint,
              hintStyle: DuneText.body(
                context,
                size: 12,
                color: tokens.textSoft,
              ),
              filled: true,
              fillColor: tokens.glassTop,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: border(tokens.controlRim),
              focusedBorder: border(const Color(0xFFE8862F)),
              border: border(tokens.controlRim),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Muncul hanya bila hari itu belum ada transaksi.'.tr,
          style: DuneText.body(context, size: 14, color: tokens.textSoft),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final m in _quick)
              DuneChip(
                label: _clock(m),
                selected: value == m,
                onTap: () => _setQuick(m),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Atau atur sendiri'.tr,
          style: DuneText.body(context, size: 13, color: tokens.textSoft),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            field(const Key('reminder-hour'), _hour, 'Jam'.tr),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(':', style: DuneText.amount(context, size: 28)),
            ),
            field(const Key('reminder-minute'), _minute, 'Menit'.tr),
          ],
        ),
        if (value == null) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Jam 00-23, menit 00-59.'.tr,
              style: DuneText.body(
                context,
                size: 12,
                color: const Color(0xFFE88A6C),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        DuneButton(
          label: 'Simpan'.tr,
          onPressed: value == null
              ? null
              : () => Navigator.of(context).pop(value),
        ),
      ],
    );
  }
}
