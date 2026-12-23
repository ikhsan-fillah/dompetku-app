import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/services/app_version.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/services/data_refresh_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/settings_tile.dart';
import '../../../app/routes/app_routes.dart';
import '../controllers/profile_controller.dart';
import '../widgets/profile_header.dart';
import '../widgets/reset_data_dialog.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileController _controller = Get.find<ProfileController>();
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

  static const _spinner = SizedBox(
    width: 20,
    height: 20,
    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.ink),
  );

  static const _chevron = Icon(
    LucideIcons.chevronRight,
    color: AppColors.mut,
    size: 18,
  );

  void _openCategories() => Get.toNamed(AppRoutes.categories);

  static String _formatMinutes(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}.'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  /// Jam pengingat harian: pilihan cepat 19.00, 20.00, 21.00 atau isi bebas.
  Future<void> _pickReminderTime() async {
    final current = _controller.dailyReminderMinutes.value;
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        side: BorderSide(color: AppColors.line),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _ReminderTimeSheet(initial: current),
      ),
    );
    if (picked != null && picked != current) {
      await _controller.setDailyReminderMinutes(picked);
    }
  }

  Future<void> _confirmReset() => confirmResetAllData(context, _controller);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        12,
        AppSpacing.page,
        130,
      ),
      children: [
        ProfileHeader(controller: _controller),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: 'Kelola'.tr),
              SettingsTile(
                icon: LucideIcons.tag,
                title: 'Kategori'.tr,
                subtitle: 'Ikon, warna, urutan, favorit'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: _openCategories,
              ),
              SettingsTile(
                icon: LucideIcons.chartPie,
                title: 'Laporan'.tr,
                subtitle: 'Perbandingan & insight'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.report),
              ),
              SettingsTile(
                icon: LucideIcons.piggyBank,
                title: 'Tabungan'.tr,
                subtitle: 'Tujuan, target, dan setoran'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.goals),
              ),
              SettingsTile(
                icon: LucideIcons.repeat,
                title: 'Transaksi berulang'.tr,
                subtitle: 'Tagihan dan langganan berulang'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.recurring),
              ),
              SettingsTile(
                icon: LucideIcons.chartColumn,
                title: 'Rekap'.tr,
                subtitle: 'Putar ulang bulan atau tahun mana pun'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.recaps),
              ),
              SettingsTile(
                icon: LucideIcons.medal,
                title: 'Medali'.tr,
                subtitle: 'Penanda kebiasaan baik yang sudah kamu raih'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.medals),
              ),
              SettingsTile(
                icon: LucideIcons.calendarDays,
                title: 'Kalender'.tr,
                subtitle: 'Hari tercatat, runtun, dan tandai hari kosong'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.calendar),
              ),
              SettingsTile(
                icon: LucideIcons.scanEye,
                title: 'Deteksi otomatis'.tr,
                subtitle: 'Baca notifikasi pembayaran (Android)'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.autoDetect),
              ),
              SettingsTile(
                icon: LucideIcons.bell,
                title: 'Draf'.tr,
                subtitle: 'Terdeteksi dari notifikasi pembayaran'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                showDivider: false,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.drafts),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: 'Tampilan & data'.tr),
              AppearanceBuilder(
                builder: (context, appearance) => SettingsTile(
                  icon: LucideIcons.palette,
                  title: 'Tema'.tr,
                  subtitle: appearance.label.tr,
                  iconBackground: AppColors.paper2,
                  iconColor: AppColors.ink,
                  trailing: _chevron,
                  onTap: () => Get.toNamed(AppRoutes.theme),
                ),
              ),
              Obx(
                () => SettingsTile(
                  icon: LucideIcons.languages,
                  title: 'Bahasa'.tr,
                  subtitle: 'Bahasa tampilan aplikasi'.tr,
                  trailing: _LanguageDropdown(
                    value: _controller.language.value,
                    onChanged: _controller.setLanguage,
                  ),
                ),
              ),
              Obx(
                () => SettingsTile(
                  icon: LucideIcons.bellRing,
                  title: 'Pengingat harian'.tr,
                  subtitle: _controller.dailyReminder.value
                      ? 'Pukul @time bila hari itu belum ada catatan'.trParams({
                          'time': _formatMinutes(
                            _controller.dailyReminderMinutes.value,
                          ),
                        })
                      : 'Mati'.tr,
                  iconBackground: AppColors.paper2,
                  iconColor: AppColors.ink,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_controller.dailyReminder.value)
                        _TimeChip(
                          label: _formatMinutes(
                            _controller.dailyReminderMinutes.value,
                          ),
                          onTap: _pickReminderTime,
                        ),
                      Switch.adaptive(
                        value: _controller.dailyReminder.value,
                        activeTrackColor: AppColors.ink,
                        activeThumbColor: AppColors.paper,
                        inactiveTrackColor: AppColors.line,
                        inactiveThumbColor: Colors.white,
                        trackOutlineColor: WidgetStateProperty.all(
                          Colors.transparent,
                        ),
                        onChanged: _controller.setDailyReminder,
                      ),
                    ],
                  ),
                  onTap: () => _controller.setDailyReminder(
                    !_controller.dailyReminder.value,
                  ),
                ),
              ),
              Obx(
                () => SettingsTile(
                  icon: LucideIcons.eyeOff,
                  title: 'Sembunyikan nominal di widget'.tr,
                  subtitle: 'Widget layar utama menampilkan Rp ••••'.tr,
                  iconBackground: AppColors.paper2,
                  iconColor: AppColors.ink,
                  trailing: Switch.adaptive(
                    value: _controller.widgetHideAmounts.value,
                    activeTrackColor: AppColors.ink,
                    activeThumbColor: AppColors.paper,
                    inactiveTrackColor: AppColors.line,
                    inactiveThumbColor: Colors.white,
                    trackOutlineColor: WidgetStateProperty.all(
                      Colors.transparent,
                    ),
                    onChanged: _controller.setWidgetHideAmounts,
                  ),
                  onTap: () => _controller.setWidgetHideAmounts(
                    !_controller.widgetHideAmounts.value,
                  ),
                ),
              ),
              Obx(
                () => SettingsTile(
                  icon: LucideIcons.inbox,
                  title: 'Notifikasi draf'.tr,
                  subtitle:
                      'Kabari pembayaran terdeteksi, angka di ikon app'.tr,
                  iconBackground: AppColors.paper2,
                  iconColor: AppColors.ink,
                  trailing: Switch.adaptive(
                    value: _controller.draftNotifications.value,
                    activeTrackColor: AppColors.ink,
                    activeThumbColor: AppColors.paper,
                    inactiveTrackColor: AppColors.line,
                    inactiveThumbColor: Colors.white,
                    trackOutlineColor: WidgetStateProperty.all(
                      Colors.transparent,
                    ),
                    onChanged: _controller.setDraftNotifications,
                  ),
                  onTap: () => _controller.setDraftNotifications(
                    !_controller.draftNotifications.value,
                  ),
                ),
              ),
              SettingsTile(
                icon: LucideIcons.archive,
                title: 'Cadangan data'.tr,
                subtitle: 'Cadangkan, pulihkan, ekspor Excel'.tr,
                iconBackground: AppColors.paper2,
                iconColor: AppColors.ink,
                trailing: _chevron,
                onTap: () => Get.toNamed(AppRoutes.backup),
              ),
              Obx(
                () => SettingsTile(
                  icon: LucideIcons.trash2,
                  iconBackground: AppColors.spendSoft,
                  iconColor: AppColors.spend,
                  titleColor: AppColors.spend,
                  title: 'Hapus semua data'.tr,
                  subtitle: 'Tidak dapat dibatalkan'.tr,
                  showDivider: false,
                  trailing: _controller.resettingData.value ? _spinner : null,
                  onTap: _controller.resettingData.value ? null : _confirmReset,
                ),
              ),
            ],
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Tally @version · tanpa akun · tanpa cloud'.trParams({
                'version': AppVersion.name,
              }),
              style: AppText.mono(
                size: 10.5,
                weight: FontWeight.w400,
                color: AppColors.mut,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LanguageDropdown extends StatelessWidget {
  const _LanguageDropdown({required this.value, required this.onChanged});

  final String value;
  final Future<bool> Function(String code) onChanged;

  static const _labels = {
    AppLanguage.indonesian: 'Indonesia',
    AppLanguage.english: 'English',
  };

  @override
  Widget build(BuildContext context) => DropdownButtonHideUnderline(
    child: DropdownButton<String>(
      value: value,
      isDense: true,
      borderRadius: BorderRadius.circular(AppRadius.field),
      dropdownColor: AppColors.card,
      icon: const Icon(LucideIcons.chevronDown, size: 16, color: AppColors.mut),
      style: AppText.body(size: 12.5, weight: FontWeight.w700),
      items: [
        for (final code in AppLanguage.options)
          DropdownMenuItem(value: code, child: Text(_labels[code]!)),
      ],
      onChanged: (code) {
        if (code != null && code != value) onChanged(code);
      },
    ),
  );
}

/// Chip jam (mono) untuk pengingat harian.
class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.smallButton),
      child: Container(
        constraints: const BoxConstraints(minHeight: 36, minWidth: 64),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.paper2,
          borderRadius: BorderRadius.circular(AppRadius.smallButton),
        ),
        child: Text(
          label,
          style: AppText.mono(
            size: 12.5,
            weight: FontWeight.w600,
            color: selected ? AppColors.paper : AppColors.ink,
            letterSpacing: 0,
          ),
        ),
      ),
    ),
  );
}

/// Isi lembar jam pengingat: tiga pilihan cepat, kolom jam : menit, Simpan.
class _ReminderTimeSheet extends StatefulWidget {
  const _ReminderTimeSheet({required this.initial});

  final int initial;

  @override
  State<_ReminderTimeSheet> createState() => _ReminderTimeSheetState();
}

class _ReminderTimeSheetState extends State<_ReminderTimeSheet> {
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

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.page,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jam pengingat'.tr,
            style: AppText.display(size: 22, weight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Muncul hanya bila hari itu belum ada transaksi.'.tr,
            style: AppText.body(size: 12.5, color: AppColors.mut),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final m in _quick) ...[
                if (m != _quick.first) const SizedBox(width: 8),
                Expanded(
                  child: _TimeChip(
                    label: _ProfilePageState._formatMinutes(m),
                    selected: value == m,
                    onTap: () => _setQuick(m),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Atau atur sendiri'.tr,
            style: AppText.body(
              size: 12,
              weight: FontWeight.w700,
              color: AppColors.ink2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TimeField(
                key: const Key('reminder-hour'),
                controller: _hour,
                hint: 'Jam'.tr,
                onChanged: () => setState(() {}),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(':', style: AppText.display(size: 28)),
              ),
              _TimeField(
                key: const Key('reminder-minute'),
                controller: _minute,
                hint: 'Menit'.tr,
                onChanged: () => setState(() {}),
              ),
            ],
          ),
          if (value == null) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Jam 00-23, menit 00-59.'.tr,
                style: AppText.body(size: 11.5, color: AppColors.spend),
              ),
            ),
          ],
          const SizedBox(height: 20),
          AppButton(
            label: 'Simpan'.tr,
            onPressed: value == null
                ? null
                : () => Navigator.of(context).pop(value),
          ),
        ],
      ),
    );
  }
}

/// Kolom kecil dua digit untuk jam atau menit.
class _TimeField extends StatelessWidget {
  const _TimeField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: color),
    );
    return SizedBox(
      width: 76,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 2,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => onChanged(),
        style: AppText.mono(
          size: 24,
          weight: FontWeight.w600,
          letterSpacing: 0,
        ),
        decoration: InputDecoration(
          counterText: '',
          hintText: hint,
          hintStyle: AppText.body(size: 12, color: AppColors.mut),
          filled: true,
          fillColor: AppColors.paper2,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: border(Colors.transparent),
          focusedBorder: border(AppColors.ink),
          border: border(Colors.transparent),
        ),
      ),
    );
  }
}
