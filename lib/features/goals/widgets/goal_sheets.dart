import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/skin.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_date_picker.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/motion.dart';
import '../controllers/goals_controller.dart';
import '../models/goal_entry.dart';
import '../models/savings_goal.dart';

const _emojis = ['💻', '🏝️', '🛡️', '🏠', '🚗', '🎓', '💍', '📱', '✈️', '🎁'];

/// Lembar bawah yang mengikuti tema pemanggil: kaca Dune di dalam [DuneScope],
/// lembar biasa di tampilan klasik. Ruang keyboard diatur di sini.
Future<T?> _showSheet<T>(
  BuildContext context,
  Widget Function(BuildContext) child,
) {
  final dune = DuneTokens.maybeOf(context) != null ? Theme.of(context) : null;
  Widget padded(BuildContext sheetContext) => Padding(
    padding: EdgeInsets.only(
      bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
    ),
    child: child(sheetContext),
  );
  if (dune == null) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: padded,
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xA6100A06),
    builder: (sheetContext) => Theme(
      data: dune,
      child: DuneSheetSurface(child: padded(sheetContext)),
    ),
  );
}

/// Lembar tambah/ubah tujuan tabungan.
Future<bool> showGoalFormSheet(
  BuildContext context, {
  SavingsGoal? goal,
}) async {
  final saved = await _showSheet<bool>(context, (_) => _GoalForm(goal: goal));
  return saved == true;
}

/// Lembar setor atau ambil uang dari tujuan. Merayakan bila target tercapai.
Future<void> showGoalDepositSheet(
  BuildContext context,
  SavingsGoal goal,
) async {
  final reached = await _showSheet<bool>(
    context,
    (_) => _DepositForm(goal: goal),
  );
  if (reached == true && context.mounted) {
    await showGoalReachedDialog(context, goal);
  }
}

/// Perayaan kecil, sekali saat tujuan pertama kali mencapai 100%.
Future<void> showGoalReachedDialog(BuildContext context, SavingsGoal goal) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final skin = Skin.of(dialogContext);
      return Dialog(
        backgroundColor: skin.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.hero),
          side: BorderSide(color: skin.line),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 420),
                curve: Curves.elasticOut,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: const Text('🎉', style: TextStyle(fontSize: 52)),
              ),
              const SizedBox(height: 10),
              Text(
                '@name tercapai!'.trParams({'name': goal.name}),
                textAlign: TextAlign.center,
                style: skin.display(context, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                'Target @amount sudah terkumpul.'.trParams({
                  'amount': formatIdr(goal.targetAmount),
                }),
                textAlign: TextAlign.center,
                style: skin.body(context, size: 13, color: skin.ink2),
              ),
              const SizedBox(height: 18),
              AppButton(
                label: 'Mantap'.tr,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Format ribuan saat mengetik nominal (1.500.000).
class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = formatIdrPlain(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

int _digits(TextEditingController controller) =>
    int.tryParse(controller.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

InputDecoration _decoration(
  BuildContext context,
  String label, {
  String? prefix,
}) {
  final skin = Skin.of(context);
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.field),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    labelText: label,
    prefixText: prefix,
    filled: true,
    fillColor: skin.card,
    labelStyle: skin.body(context, size: 12.5, color: skin.ink2),
    enabledBorder: border(skin.line),
    focusedBorder: border(skin.ink),
    border: border(skin.line),
  );
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Row(
      children: [
        Expanded(child: Text(text, style: skin.display(context, size: 20))),
        IconButton(
          tooltip: 'Tutup'.tr,
          onPressed: () => Navigator.of(context).pop(false),
          icon: Icon(LucideIcons.x, size: 18, color: skin.ink),
        ),
      ],
    );
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm({this.goal});

  final SavingsGoal? goal;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  late final _name = TextEditingController(text: widget.goal?.name ?? '');
  late final _target = TextEditingController(
    text: widget.goal == null ? '' : formatIdrPlain(widget.goal!.targetAmount),
  );
  late final _saved = TextEditingController(
    text: widget.goal == null || widget.goal!.savedAmount == 0
        ? ''
        : formatIdrPlain(widget.goal!.savedAmount),
  );
  late String _emoji = widget.goal?.emoji ?? _emojis.first;
  late DateTime? _date = widget.goal?.targetDate;
  late int _percent = widget.goal?.monthlyPercent ?? 0;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context,
      initialDate: _date ?? DateTime(now.year, now.month + 3, now.day),
      firstDate: now,
      lastDate: DateTime(now.year + 10),
      title: 'Target tanggal'.tr,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final target = _digits(_target);
    if (name.isEmpty) {
      setState(() => _error = 'Nama tujuan wajib diisi.'.tr);
      return;
    }
    if (target <= 0) {
      setState(() => _error = 'Target harus lebih dari nol.'.tr);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final now = DateTime.now();
    final base =
        widget.goal ??
        SavingsGoal(
          name: name,
          emoji: _emoji,
          targetAmount: target,
          createdAt: now,
          updatedAt: now,
        );
    final goal = base.copyWith(
      name: name,
      emoji: _emoji,
      targetAmount: target,
      savedAmount: _digits(_saved),
      targetDate: _date,
      clearTargetDate: _date == null,
      monthlyPercent: _percent == 0 ? null : _percent,
      clearMonthlyPercent: _percent == 0,
    );
    final ok = await Get.find<GoalsController>().save(goal);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetTitle(
            widget.goal == null ? 'Tujuan baru'.tr : 'Edit tujuan'.tr,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final emoji in _emojis)
                Semantics(
                  button: true,
                  selected: emoji == _emoji,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() => _emoji = emoji);
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: emoji == _emoji ? skin.well : skin.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: emoji == _emoji ? skin.ink : skin.line,
                          width: emoji == _emoji ? 1.5 : 1,
                        ),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: _decoration(
              context,
              'Nama tujuan, contoh: Laptop baru'.tr,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('goal-target'),
            controller: _target,
            keyboardType: TextInputType.number,
            inputFormatters: [_ThousandsFormatter()],
            decoration: _decoration(context, 'Target'.tr, prefix: 'Rp '),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('goal-saved'),
            controller: _saved,
            keyboardType: TextInputType.number,
            inputFormatters: [_ThousandsFormatter()],
            decoration: _decoration(
              context,
              'Sudah terkumpul (opsional)'.tr,
              prefix: 'Rp ',
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: skin.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.field),
              side: BorderSide(color: skin.line),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.field),
              onTap: _pickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.calendar, size: 18, color: skin.ink2),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _date == null
                            ? 'Target tanggal (opsional)'.tr
                            : DateLabel.day(_date!),
                        style: skin.body(
                          context,
                          size: 13.5,
                          color: _date == null ? skin.mut : skin.ink,
                        ),
                      ),
                    ),
                    if (_date != null)
                      IconButton(
                        tooltip: 'Hapus tanggal'.tr,
                        onPressed: () => setState(() => _date = null),
                        icon: Icon(LucideIcons.x, size: 16, color: skin.mut),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _PlanDial(
            percent: _percent,
            onChanged: (value) => setState(() => _percent = value),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: skin.body(
                context,
                size: 12,
                weight: FontWeight.w700,
                color: skin.alert,
              ),
            ),
          ],
          const SizedBox(height: 16),
          AppButton(
            label: widget.goal == null
                ? 'Simpan tujuan'.tr
                : 'Simpan perubahan'.tr,
            icon: LucideIcons.check,
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

class _DepositForm extends StatefulWidget {
  const _DepositForm({required this.goal});

  final SavingsGoal goal;

  @override
  State<_DepositForm> createState() => _DepositFormState();
}

class _DepositFormState extends State<_DepositForm> {
  final _amount = TextEditingController();
  bool _withdraw = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  static const _step = 100000;

  /// Tombol cepat: menambah atau mengurangi isian sebesar [_step].
  void _nudge(int delta) {
    final next = (_digits(_amount) + delta).clamp(0, 1 << 40);
    final text = next == 0 ? '' : formatIdrPlain(next);
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _error = null);
  }

  Future<void> _save() async {
    final amount = _digits(_amount);
    if (amount <= 0) {
      setState(() => _error = 'Nominal harus lebih dari nol.'.tr);
      return;
    }
    final reached = await Get.find<GoalsController>().deposit(
      widget.goal,
      _withdraw ? -amount : amount,
    );
    if (mounted) Navigator.of(context).pop(reached);
  }

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final goal = widget.goal;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetTitle('${goal.emoji}  ${goal.name}'),
          Text(
            '@saved dari @target'.trParams({
              'saved': formatIdr(goal.savedAmount),
              'target': formatIdr(goal.targetAmount),
            }),
            style: skin.mono(context, size: 12, color: skin.ink2),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: skin.well,
              borderRadius: BorderRadius.circular(AppRadius.field),
            ),
            child: Row(
              children: [
                for (final withdraw in [false, true])
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _withdraw = withdraw),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _withdraw == withdraw
                              ? (withdraw ? skin.spend : skin.earn)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                        ),
                        child: Text(
                          withdraw ? 'Ambil'.tr : 'Setor'.tr,
                          style: skin.body(
                            context,
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: _withdraw == withdraw
                                ? (skin.isDune ? skin.onInk : Colors.white)
                                : skin.mut,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('goal-deposit'),
            controller: _amount,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [_ThousandsFormatter()],
            decoration: _decoration(context, 'Nominal'.tr, prefix: 'Rp '),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('goal-step-minus'),
                  onPressed: () => _nudge(-_step),
                  child: Text('−100 rb'.tr),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('goal-step-plus'),
                  onPressed: () => _nudge(_step),
                  child: Text('+100 rb'.tr),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: skin.body(
                context,
                size: 12,
                weight: FontWeight.w700,
                color: skin.alert,
              ),
            ),
          ],
          const SizedBox(height: 16),
          AppButton(
            label: _withdraw ? 'Ambil dari tabungan'.tr : 'Tambah setoran'.tr,
            icon: LucideIcons.check,
            onPressed: _save,
          ),
          const SizedBox(height: 6),
          Center(
            child: PopOnChange(
              trigger: _withdraw,
              child: Text(
                _withdraw
                    ? 'Mengurangi jumlah yang terkumpul'.tr
                    : 'Menambah jumlah yang terkumpul'.tr,
                style: skin.body(context, size: 11.5, color: skin.mut),
              ),
            ),
          ),
          _History(goal: goal),
        ],
      ),
    );
  }
}

/// Dial persen rencana sisihkan: 0 berarti tanpa rencana. Hanya rencana; uang
/// tidak berpindah sendiri.
class _PlanDial extends StatelessWidget {
  const _PlanDial({required this.percent, required this.onChanged});

  final int percent;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final controller = Get.isRegistered<GoalsController>()
        ? Get.find<GoalsController>()
        : null;
    final plan = percent == 0 || controller == null
        ? null
        : monthlyPlan(
            percent: percent,
            lastIncomes: controller.monthlyIncomes.toList(),
          );
    final summary = percent == 0
        ? 'Tanpa rencana sisihkan'.tr
        : plan == null
        ? '@percent% pemasukan · belum ada pemasukan untuk dihitung'.trParams({
            'percent': '$percent',
          })
        : '@percent% pemasukan · sekitar @amount per bulan'.trParams({
            'percent': '$percent',
            'amount': formatIdr(plan),
          });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sisihkan tiap bulan'.tr,
          style: skin.body(context, size: 13, weight: FontWeight.w700),
        ),
        Semantics(
          label: 'Persen pemasukan yang disisihkan'.tr,
          child: Slider(
            key: const Key('goal-plan'),
            value: percent.toDouble(),
            max: 50,
            divisions: 50,
            label: percent == 0 ? null : '$percent%',
            onChanged: (value) => onChanged(value.round()),
          ),
        ),
        Text(summary, style: skin.body(context, size: 12, color: skin.ink2)),
        const SizedBox(height: 2),
        Text(
          'Hanya rencana; uang tidak berpindah sendiri.'.tr,
          style: skin.body(context, size: 11, color: skin.mut),
        ),
      ],
    );
  }
}

/// Riwayat setoran satu tujuan: lima terbaru.
class _History extends StatelessWidget {
  const _History({required this.goal});

  final SavingsGoal goal;

  String _label(GoalEntry entry) => switch (entry.kind) {
    GoalEntryKind.opening => 'Saldo awal'.tr,
    GoalEntryKind.adjust => 'Disesuaikan'.tr,
    GoalEntryKind.move => entry.amount >= 0 ? 'Setor'.tr : 'Ambil'.tr,
  };

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<GoalsController>()) return const SizedBox.shrink();
    final skin = Skin.of(context);
    return FutureBuilder<List<GoalEntry>>(
      future: Get.find<GoalsController>().entriesOf(goal),
      builder: (context, snapshot) {
        final entries = (snapshot.data ?? const <GoalEntry>[]).take(5).toList();
        if (entries.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Riwayat'.tr,
                style: skin.body(context, size: 13, weight: FontWeight.w700),
              ),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_label(entry)} · ${DateLabel.day(entry.createdAt.toLocal())}',
                          style: skin.body(
                            context,
                            size: 12.5,
                            color: skin.ink2,
                          ),
                        ),
                      ),
                      Text(
                        '${entry.amount >= 0 ? '+' : '−'}${formatIdr(entry.amount.abs())}',
                        style: skin.mono(
                          context,
                          size: 12.5,
                          color: entry.amount >= 0 ? skin.earn : skin.spend,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
