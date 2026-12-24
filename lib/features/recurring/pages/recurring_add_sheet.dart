import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/skin.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/category_icon_box.dart';
import '../../../core/services/shared_prefs_service.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../widgets/dune_recurring_form.dart';
import '../widgets/dune_reminder_time.dart';
import '../../../core/widgets/lift_segmented.dart';
import '../../category/models/category_model.dart';
import '../../category/repositories/category_repository.dart';
import '../controllers/recurring_form_controller.dart';
import '../models/recurring_rule.dart';
import '../services/recurring_reminders.dart';
import '../../../core/widgets/app_date_picker.dart';
import '../../../core/widgets/app_switch.dart';

/// Sheet tambah atau ubah recurring (§9.2). [edit] mengisi form dengan aturan
/// yang sudah ada. Simpan menutup sheet bila berhasil.
Future<bool> showRecurringAddSheet(
  BuildContext context, {
  CategoryRepository? categories,
  RecurringRule? edit,
}) async {
  final form = Get.find<RecurringFormController>();
  if (edit == null) {
    form.startNew();
  } else {
    form.startEdit(edit);
  }
  // Dune: lembar berdiri seperti satu layar dengan gurun siang di belakang.
  final dune = DuneTokens.maybeOf(context) != null ? Theme.of(context) : null;
  if (dune != null) {
    final saved = await showDuneScreenSheet<bool>(
      context,
      dune: dune,
      dismissResult: false,
      scene: duneRecurringFormScene,
      builder: (_) => _RecurringAddBody(categories: categories),
    );
    return saved == true;
  }
  final saved = await showSkinSheet<bool>(
    context,
    (_) => _RecurringAddBody(categories: categories),
    dragHandle: true,
  );
  return saved == true;
}

class _RecurringAddBody extends StatefulWidget {
  const _RecurringAddBody({this.categories});

  final CategoryRepository? categories;

  @override
  State<_RecurringAddBody> createState() => _RecurringAddBodyState();
}

class _RecurringAddBodyState extends State<_RecurringAddBody> {
  late final RecurringFormController _form =
      Get.find<RecurringFormController>();
  late final TextEditingController _name = TextEditingController(
    text: _form.name.value,
  );
  late final TextEditingController _amount = TextEditingController(
    text: _form.amountDigits.value,
  );
  List<CategoryModel> _all = const [];

  /// Jam pengingat (menit sejak tengah malam), satu untuk semua aturan.
  int _reminderMinutes = 8 * 60;

  /// Izin notifikasi ditolak saat sakelar pengingat dinyalakan.
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadReminderMinutes();
  }

  Future<void> _loadReminderMinutes() async {
    if (!Get.isRegistered<SharedPrefsService>()) return;
    final minutes = await Get.find<SharedPrefsService>()
        .getRecurringReminderMinutes();
    if (!mounted) return;
    setState(() => _reminderMinutes = minutes);
  }

  /// Menyalakan pengingat meminta izin dulu; bila ditolak sakelar tetap mati
  /// dan penjelasan tampil.
  Future<void> _setRemind(int? value) async {
    if (value != null && _form.remindDaysBefore.value == null) {
      final granted = await _requestNotificationPermission();
      if (!mounted) return;
      if (!granted) {
        setState(() => _permissionDenied = true);
        return;
      }
    }
    _select(() {
      _permissionDenied = false;
      _form.remindDaysBefore.value = value;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final repo =
        widget.categories ??
        (Get.isRegistered<CategoryRepository>()
            ? Get.find<CategoryRepository>()
            : null);
    if (repo == null) return;
    final all = await repo.getAll();
    if (!mounted) return;
    setState(() {
      _all = all;
    });
  }

  List<CategoryModel> get _options =>
      _all.where((c) => c.type == _transactionType(_form.type.value)).toList();

  TransactionType _transactionType(RecurringType type) =>
      type == RecurringType.income
      ? TransactionType.income
      : TransactionType.expense;

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context,
      initialDate: _form.startDate.value ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) _form.startDate.value = picked;
  }

  Future<void> _pickReminderTime() async {
    if (DuneTokens.maybeOf(context) != null) {
      final minutes = await showDuneReminderTime(context, _reminderMinutes);
      if (minutes != null && mounted) {
        setState(() => _reminderMinutes = minutes);
      }
      return;
    }
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _reminderMinutes ~/ 60,
        minute: _reminderMinutes % 60,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _reminderMinutes = picked.hour * 60 + picked.minute);
    }
  }

  /// Tanpa layanan pengingat (mis. di tes) dianggap diizinkan.
  Future<bool> _requestNotificationPermission() async {
    if (!Get.isRegistered<RecurringReminderService>()) return true;
    return Get.find<RecurringReminderService>().requestPermission();
  }

  void _select(VoidCallback change) {
    change();
    setState(() {});
  }

  Future<void> _save() async {
    _form.name.value = _name.text;
    if (_form.remindDaysBefore.value != null &&
        Get.isRegistered<SharedPrefsService>()) {
      await Get.find<SharedPrefsService>().setRecurringReminderMinutes(
        _reminderMinutes,
      );
    }
    final ok = await _form.save();
    if (!mounted) return;
    if (ok) Navigator.of(context).pop(true);
  }

  Widget _buildDune(BuildContext context) => Obx(
    () => DuneRecurringForm(
      title: _form.isEditing
          ? 'Ubah transaksi berulang'.tr
          : 'Transaksi berulang baru'.tr,
      saveLabel: _form.isEditing
          ? 'Simpan perubahan'.tr
          : 'Simpan transaksi berulang'.tr,
      type: _form.type.value,
      onType: (t) => _select(() {
        _form.type.value = t;
        _form.categoryId.value = null;
      }),
      amountController: _amount,
      onAmount: (value) => _form.amountDigits.value = value.replaceAll(
        RegExp(r'[^0-9]'),
        '',
      ),
      nameController: _name,
      categories: _options,
      categoryId: _form.categoryId.value,
      onCategory: (id) => _select(() => _form.categoryId.value = id),
      frequency: _form.frequency.value,
      onFrequency: (f) => _select(() => _form.frequency.value = f),
      startDate: _form.startDate.value ?? DateTime.now(),
      onPickDate: _pickStartDate,
      mode: _form.mode.value,
      onMode: (m) => _select(() => _form.mode.value = m),
      remindDaysBefore: _form.remindDaysBefore.value,
      onRemind: _setRemind,
      reminderMinutes: _reminderMinutes,
      onMinutes: (value) => setState(() => _reminderMinutes = value),
      permissionDenied: _permissionDenied,
      error: _form.error.value,
      saving: _form.saving.value,
      onSave: _save,
      onClose: () => Navigator.of(context).pop(false),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    if (skin.isDune) return _buildDune(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _form.isEditing
                      ? 'Ubah transaksi berulang'.tr
                      : 'Transaksi berulang baru'.tr,
                  style: skin.display(context, size: 19),
                ),
              ),
              IconButton(
                tooltip: 'Tutup'.tr,
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(LucideIcons.x, size: 18),
                color: skin.ink,
              ),
            ],
          ),
          const SizedBox(height: 8),
          LiftSegmented<RecurringType>(
            activeLabelColor: skin.isDune
                ? const Color(0xFF1A0F08)
                : Colors.white,
            inactiveLabelColor: skin.mut,
            segments: [
              for (final t in RecurringType.values)
                LiftSegment(
                  value: t,
                  label: t == RecurringType.income
                      ? 'Pemasukan'.tr
                      : 'Pengeluaran'.tr,
                  color: t == RecurringType.income ? skin.earn : skin.spend,
                ),
            ],
            selected: _form.type.value,
            onChanged: (t) => _select(() {
              _form.type.value = t;
              _form.categoryId.value = null;
            }),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            style: skin.body(context, size: 13.5),
            decoration: _fieldDecoration(context, 'Nama, contoh: Spotify'.tr),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('amount'),
            controller: _amount,
            keyboardType: TextInputType.number,
            style: skin.mono(context, size: 13.5),
            decoration: _fieldDecoration(
              context,
              'Jumlah (Rp), contoh: 55000'.tr,
            ),
            onChanged: (value) {
              _form.amountDigits.value = value.replaceAll(
                RegExp(r'[^0-9]'),
                '',
              );
            },
          ),
          _Label('Kategori'.tr),
          _CategoryRow(
            options: _options,
            selected: _form.categoryId.value,
            onSelect: (id) => _select(() => _form.categoryId.value = id),
          ),
          _Label('Berulang setiap'.tr),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final option in RecurringFrequency.values)
                AppChip(
                  label: _frequencyLabel(option),
                  selected: _form.frequency.value == option,
                  onTap: () => _select(() => _form.frequency.value = option),
                ),
              Obx(
                () => _DateChip(
                  date: _form.startDate.value ?? DateTime.now(),
                  onTap: _pickStartDate,
                ),
              ),
            ],
          ),
          _Label('Saat tanggalnya tiba'.tr),
          LiftSegmented<RecurringMode>(
            activeLabelColor: skin.isDune
                ? const Color(0xFF1A0F08)
                : Colors.white,
            inactiveLabelColor: skin.mut,
            segments: [
              for (final m in RecurringMode.values)
                LiftSegment(
                  value: m,
                  label: m == RecurringMode.ask
                      ? 'Tanya dulu'.tr
                      : 'Catat otomatis'.tr,
                  color: skin.pick,
                ),
            ],
            selected: _form.mode.value,
            onChanged: (m) => _select(() => _form.mode.value = m),
          ),
          _Label('Pengingat'.tr),
          _ReminderSection(
            daysBefore: _form.remindDaysBefore.value,
            onChanged: _setRemind,
            minutes: _reminderMinutes,
            permissionDenied: _permissionDenied,
            onPickTime: _pickReminderTime,
          ),
          Obx(() {
            final message = _form.error.value;
            if (message == null) return const SizedBox(height: 12);
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                message,
                style: skin.body(
                  context,
                  size: 12,
                  weight: FontWeight.w700,
                  color: skin.alert,
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Obx(
            () => AppButton(
              label: _form.isEditing
                  ? 'Simpan perubahan'.tr
                  : 'Simpan transaksi berulang'.tr,
              icon: Icons.check_rounded,
              loading: _form.saving.value,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(BuildContext context, String hint) {
    final skin = Skin.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: skin.body(context, size: 13, color: skin.mut),
      filled: true,
      fillColor: skin.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(skin.line),
      focusedBorder: border(skin.pick),
      border: border(skin.line),
    );
  }

  String _frequencyLabel(RecurringFrequency f) => switch (f) {
    RecurringFrequency.weekly => 'Mingguan'.tr,
    RecurringFrequency.monthly => 'Bulanan'.tr,
    RecurringFrequency.yearly => 'Tahunan'.tr,
  };
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text.toUpperCase(), style: Skin.of(context).label(context)),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        side: BorderSide(color: skin.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.calendar, size: 14, color: skin.ink),
              const SizedBox(width: 6),
              Text(
                'Mulai @date'.trParams({'date': DateLabel.day(date)}),
                style: skin.body(
                  context,
                  size: 12,
                  weight: FontWeight.w600,
                  color: skin.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<CategoryModel> options;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Belum ada kategori untuk jenis ini.'.tr,
          style: Skin.of(
            context,
          ).body(context, size: 12, color: Skin.of(context).mut),
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final category in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _CategoryChoice(
                category: category,
                selected: category.id == selected,
                onTap: () => onSelect(category.id!),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CategoryModel category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.smallButton),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 60,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? skin.well : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.smallButton),
            border: Border.all(
              color: selected ? skin.pick : Colors.transparent,
            ),
          ),
          child: Column(
            children: [
              CategoryIconBox.category(
                iconKey: category.iconKey,
                color: CategoryStyle.color(category.colorValue),
              ),
              const SizedBox(height: 4),
              Text(
                category.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: skin.body(
                  context,
                  size: 10,
                  weight: selected ? FontWeight.w700 : FontWeight.w400,
                  color: selected ? skin.ink : skin.mut,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nominal ditampilkan dengan format IDR di label (dipakai di tampilan lain).
String recurringAmountLabel(int amount) => formatIdr(amount);

/// "Ingatkan aku": sakelar dan pilihan waktu pengingat.
class _ReminderSection extends StatelessWidget {
  const _ReminderSection({
    required this.daysBefore,
    required this.onChanged,
    required this.minutes,
    required this.permissionDenied,
    required this.onPickTime,
  });

  /// null mati, 0 hari itu, 1 sehari sebelum.
  final int? daysBefore;
  final ValueChanged<int?> onChanged;

  /// Jam pengingat, menit sejak tengah malam.
  final int minutes;
  final bool permissionDenied;
  final VoidCallback onPickTime;

  String get _time =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}.${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final on = daysBefore != null;
    final skin = Skin.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 12),
      decoration: BoxDecoration(
        color: skin.card,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: skin.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ingatkan aku'.tr,
                      style: skin.body(
                        context,
                        size: 13,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Notifikasi di hari transaksi'.tr,
                      style: skin.body(context, size: 11, color: skin.mut),
                    ),
                  ],
                ),
              ),
              AppSwitch(
                value: on,
                onChanged: (value) => onChanged(value ? 0 : null),
              ),
            ],
          ),
          if (on) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppChip(
                  label: 'Hari itu'.tr,
                  selected: daysBefore == 0,
                  onTap: () => onChanged(0),
                ),
                AppChip(
                  label: '1 hari sebelum'.tr,
                  selected: daysBefore == 1,
                  onTap: () => onChanged(1),
                ),
                AppChip(
                  label: 'Jam @time'.trParams({'time': _time}),
                  selected: false,
                  onTap: onPickTime,
                ),
              ],
            ),
          ],
          if (permissionDenied && !on)
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 6),
              child: Text(
                'Izin notifikasi ditolak. Aktifkan di pengaturan perangkat supaya pengingat bisa berbunyi.'
                    .tr,
                style: skin.body(context, size: 11, color: skin.alert),
              ),
            ),
        ],
      ),
    );
  }
}
