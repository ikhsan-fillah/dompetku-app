import 'dart:async';
import 'dart:math' as math;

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
import '../../drafts/repositories/draft_repository.dart';
import '../../goals/data/goal_repository.dart';
import '../../recurring/repositories/recurring_repository_impl.dart';
import '../../../core/services/shared_prefs_service.dart';
import '../widgets/dune_cover.dart';
import '../widgets/dune_medal_strip.dart';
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
  final _facts = _ProfileFacts();
  final _medalKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller.loadTransactionCount();
    unawaited(_facts.load());
    if (Get.isRegistered<DataRefreshService>()) {
      _refreshWorker = ever<int>(
        Get.find<DataRefreshService>().version,
        (_) {
          _controller.loadTransactionCount();
          unawaited(_facts.load());
        },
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

  Widget _toggle({
    required IconData icon,
    required String title,
    required String Function() subtitle,
    required RxBool value,
    required ValueChanged<bool> onChanged,
    Widget Function()? extra,
    bool first = false,
  }) => Obx(
    () => _ProfileRow(
      first: first,
      icon: icon,
      title: title,
      subtitle: subtitle(),
      onTap: () => onChanged(!value.value),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (extra != null && value.value)
            // Di baris tanpa batas lebar, FittedBox perlu batas supaya
            // keterangan jam mengecil dan tidak meluap di layar sempit.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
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
    final inset = math.max(0.0, MediaQuery.viewPaddingOf(context).top - 44);
    final coverHeight =
        MediaQuery.sizeOf(context).width * duneCoverRatio + inset;
    return Scaffold(
      body: Stack(
        children: [
          // Daftar menggulir di bawah sampul yang diam; yang lewat ditutup
          // sampul di y 370.
          Positioned.fill(
            child: ListView(
              padding: EdgeInsets.only(top: coverHeight + 14, bottom: 130),
              children: [
                DuneMedalStrip(key: _medalKey),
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
                            _ProfileRow(
                              first: true,
                              icon: DuneIcons.kategori,
                              title: 'Kategori'.tr,
                              subtitle: 'Ikon, warna, urutan'.tr,
                              onTap: () => Get.toNamed(AppRoutes.categories),
                            ),
                            Obx(
                              () => _ProfileRow(
                                icon: DuneIcons.tabungan,
                                title: 'Tabungan'.tr,
                                subtitle: _facts.goals.value == null
                                    ? 'Tujuan, target, dan setoran'.tr
                                    : '@count tujuan aktif'.trParams({
                                        'count': '${_facts.goals.value}',
                                      }),
                                onTap: () => Get.toNamed(AppRoutes.goals),
                              ),
                            ),
                            Obx(
                              () => _ProfileRow(
                                icon: DuneIcons.berulang,
                                title: 'Transaksi berulang'.tr,
                                subtitle: _facts.recurring.value == null
                                    ? 'Tagihan dan langganan berulang'.tr
                                    : '@count tagihan dan langganan'.trParams({
                                        'count': '${_facts.recurring.value}',
                                      }),
                                onTap: () => Get.toNamed(AppRoutes.recurring),
                              ),
                            ),
                            _ProfileRow(
                              icon: DuneIcons.deteksi,
                              title: 'Deteksi otomatis'.tr,
                              subtitle: 'Baca notifikasi pembayaran'.tr,
                              onTap: () => Get.toNamed(AppRoutes.autoDetect),
                            ),
                            Obx(
                              () => _ProfileRow(
                                icon: DuneIcons.draf,
                                title: 'Draf'.tr,
                                subtitle: _facts.drafts.value == null
                                    ? 'Terdeteksi dari notifikasi pembayaran'.tr
                                    : '@count menunggu konfirmasi'.trParams({
                                        'count': '${_facts.drafts.value}',
                                      }),
                                onTap: () => Get.toNamed(AppRoutes.drafts),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      DunePanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            AppearanceBuilder(
                              builder: (context, appearance) => _ProfileRow(
                                first: true,
                                icon: DuneIcons.tema,
                                title: 'Tema'.tr,
                                subtitle: appearance.label.tr,
                                onTap: () => Get.toNamed(AppRoutes.theme),
                              ),
                            ),
                            Obx(
                              () => _ProfileRow(
                                icon: DuneIcons.cadangan,
                                title: 'Cadangan data'.tr,
                                subtitle: _facts.lastBackup.value == null
                                    ? 'Cadangkan, pulihkan, ekspor Excel'.tr
                                    : _backupLabel(_facts.lastBackup.value!),
                                onTap: () => Get.toNamed(AppRoutes.backup),
                              ),
                            ),
                            Obx(() {
                              final busy = _controller.resettingData.value;
                              return _ProfileRow(
                                icon: DuneIcons.hapus,
                                iconColor: tokens.danger,
                                title: 'Hapus semua data'.tr,
                                subtitle: 'Dari ponsel ini, tidak bisa diurungkan'
                                    .tr,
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
                                    : () => confirmResetAllData(
                                        context,
                                        _controller,
                                      ),
                              );
                            }),
                          ],
                        ),
                      ),
                      // Tidak tergambar di acuan, tetap ada seperti di klasik.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
                        child: DuneSectionTitle('Lainnya'.tr),
                      ),
                      DunePanel(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _ProfileRow(
                              first: true,
                              icon: DuneIcons.laporan,
                              title: 'Laporan'.tr,
                              subtitle: 'Perbandingan & insight'.tr,
                              onTap: () => Get.toNamed(AppRoutes.report),
                            ),
                            _ProfileRow(
                              icon: DuneIcons.rekap,
                              title: 'Rekap'.tr,
                              subtitle: 'Putar ulang bulan atau tahun mana pun'
                                  .tr,
                              onTap: () => Get.toNamed(AppRoutes.recaps),
                            ),
                            _ProfileRow(
                              icon: DuneIcons.medali,
                              title: 'Medali'.tr,
                              subtitle:
                                  'Penanda kebiasaan baik yang sudah kamu raih'
                                      .tr,
                              onTap: () => Get.toNamed(AppRoutes.medals),
                            ),
                            _ProfileRow(
                              icon: DuneIcons.kalender,
                              title: 'Kalender'.tr,
                              subtitle:
                                  'Hari tercatat, runtun, dan tandai hari kosong'
                                      .tr,
                              onTap: () => Get.toNamed(AppRoutes.calendar),
                            ),
                            Obx(
                              () => _ProfileRow(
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
                                            _controller
                                                .dailyReminderMinutes
                                                .value,
                                          ),
                                        })
                                  : 'Mati'.tr,
                              value: _controller.dailyReminder,
                              onChanged: _controller.setDailyReminder,
                              extra: () => DuneChip(
                                label: _clock(
                                  _controller.dailyReminderMinutes.value,
                                ),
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
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: coverHeight + 10,
            child: ColoredBox(
              color: tokens.background,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: coverHeight,
                    child: _Cover(
                      controller: _controller,
                      onEditName: _editName,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _backupLabel(DateTime at) {
    final now = DateTime.now();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(at.year, at.month, at.day)).inDays;
    final time = _clock(at.hour * 60 + at.minute);
    if (days == 0) return 'Terakhir hari ini, @time'.trParams({'time': time});
    if (days == 1) return 'Terakhir kemarin, @time'.trParams({'time': time});
    return 'Terakhir @date'.trParams({
      'date': '${at.day} ${AppLanguage.monthLong(at.month)} ${at.year}',
    });
  }
}

/// Jumlah yang tampil di subjudul menu Profil. Kosong (null) selama belum
/// terbaca atau bila sumbernya tidak terpasang; baris lalu memakai
/// keterangan tetap.
class _ProfileFacts {
  final goals = Rxn<int>();
  final recurring = Rxn<int>();
  final drafts = Rxn<int>();
  final lastBackup = Rxn<DateTime>();

  Future<void> load() async {
    await Future.wait([
      _try(() async {
        if (!Get.isRegistered<GoalRepository>()) return;
        final all = await Get.find<GoalRepository>().getAll();
        goals.value = all.where((g) => !g.isReached).length;
      }),
      _try(() async {
        if (!Get.isRegistered<RecurringRepositoryImpl>()) return;
        final all = await Get.find<RecurringRepositoryImpl>().getAll();
        recurring.value = all.where((r) => r.isActive).length;
      }),
      _try(() async {
        if (!Get.isRegistered<DraftRepository>()) return;
        drafts.value = await Get.find<DraftRepository>().countPending();
      }),
      _try(() async {
        if (!Get.isRegistered<SharedPrefsService>()) return;
        lastBackup.value = await Get.find<SharedPrefsService>()
            .getLastBackupAt();
      }),
    ]);
  }

  static Future<void> _try(Future<void> Function() body) async {
    try {
      await body();
    } catch (_) {
      // Subjudul tetap keterangan umum.
    }
  }
}

/// Satu baris menu Profil: ikon 22 di x 20, judul 15 dan keterangan 12,5
/// sebaris tinggi 73 (acuan L48).
class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.first = false,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool first;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final row = DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: tokens.hairline)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 73),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 14, 14),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconColor ?? tokens.accent),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        weight: FontWeight.w600,
                        height: 23 / 15,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DuneText.body(
                          context,
                          size: 12.5,
                          height: 19 / 12.5,
                          weight: FontWeight.w400,
                          color: tokens.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              trailing ??
                  Icon(DuneIcons.kanan, size: 18, color: tokens.textMuted),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: onTap, child: row),
        ),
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
          bottom: 5,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Obx(() {
                  final count = controller.transactionCount.value;
                  final since = controller.sinceLabel;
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
                                    style:
                                        DuneText.amount(
                                          context,
                                          size: 48,
                                        ).copyWith(
                                          fontWeight: FontWeight.w700,
                                          height: 1,
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        since ??
                            (count == null
                                ? ''
                                : count == 1
                                ? '1 transaksi tercatat'.tr
                                : '@count transaksi tercatat'.trParams({
                                    'count': '$count',
                                  })),
                        key: const Key('profile-since'),
                        style: DuneText.body(
                          context,
                          weight: FontWeight.w400,
                          height: 23 / 15,
                          color: tokens.isDay
                              ? const Color(0xFF432E1E)
                              : const Color(0xFFF0D9B8),
                        ),
                      ),
                    ],
                  );
                }),
              ),
              const SizedBox(width: 12),
              Padding(
                // Di atas penanda urutan sampul.
                padding: const EdgeInsets.only(bottom: 25),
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
