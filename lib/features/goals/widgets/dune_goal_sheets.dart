import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_date_picker.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_dial.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_sheet.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_vessel.dart';
import '../../../core/widgets/lift_segmented.dart';
import '../../../core/widgets/motion.dart';
import '../controllers/goals_controller.dart';
import '../models/goal_entry.dart';
import '../models/savings_goal.dart';
import '../services/goal_insight.dart';
import 'dune_goal_icons.dart';
import 'goal_input.dart';

/// Alas lembar Dune: warna cokelat tua (atau pasir di siang hari) di bawah
/// kaca tembus pandang, supaya warnanya tidak ikut pucat oleh pemandangan.
class _SheetBase extends StatelessWidget {
  const _SheetBase({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: tokens.isDay
                ? const [Color(0xFFE4CCA6), Color(0xFFE6D0AE)]
                : const [Color(0xFF1F120B), Color(0xFF130B07)],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Warna teks bernuansa air di Dune (jumlah terkumpul, nominal setoran).
Color duneWaterText(DuneTokens tokens, {bool bright = false}) => tokens.isDay
    ? const Color(0xFF124A70)
    : (bright ? const Color(0xFFA9DBF8) : const Color(0xFF8FD0F6));

/// Pilihan di menu tekan-lama sebuah tujuan.
enum DuneGoalAction { edit, delete }

/// Membuka pilihan Edit dan Hapus untuk [goal] (tema Dune). Fungsi yang di
/// tampilan klasik ada lewat geser.
Future<DuneGoalAction?> showDuneGoalMenu(
  BuildContext context,
  SavingsGoal goal,
) => showSkinSheet<DuneGoalAction>(
  context,
  (sheetContext) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            goal.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DuneText.title(sheetContext, size: 22),
          ),
        ),
        const SizedBox(height: 16),
        DuneButton(
          label: 'Edit tujuan'.tr,
          icon: DuneIcons.ubah,
          kind: DuneButtonKind.ghost,
          onPressed: () => Navigator.of(sheetContext).pop(DuneGoalAction.edit),
        ),
        const SizedBox(height: 10),
        DuneButton(
          label: 'Hapus tujuan'.tr,
          icon: DuneIcons.hapus,
          kind: DuneButtonKind.danger,
          onPressed: () =>
              Navigator.of(sheetContext).pop(DuneGoalAction.delete),
        ),
      ],
    ),
  ),
);

/// Lembar penuh Dune: pemandangan buram memenuhi layar dengan bejana di
/// atasnya, dan lembar naik dari bawah. [top] digambar di atas pemandangan,
/// [sheet] di dasar layar.
Future<T?> _showDuneFull<T>(
  BuildContext context, {
  required Widget Function(BuildContext) top,
  required Widget Function(BuildContext) sheet,
  DuneScene scene = DuneScene.tabungan,
  bool dismissible = true,
}) {
  final dune = Theme.of(context);
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showGeneralDialog<T>(
    context: context,
    barrierLabel: 'Tutup'.tr,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: reduce
        ? Duration.zero
        : const Duration(milliseconds: 360),
    pageBuilder: (routeContext, animation, _) => Theme(
      data: dune,
      child: Material(
        type: MaterialType.transparency,
        child: _FullFrame(
          animation: animation,
          scene: scene,
          onDismiss: dismissible
              ? () => Navigator.of(routeContext).maybePop()
              : null,
          top: top(routeContext),
          sheet: sheet(routeContext),
        ),
      ),
    ),
  );
}

class _FullFrame extends StatelessWidget {
  const _FullFrame({
    required this.animation,
    required this.scene,
    required this.onDismiss,
    required this.top,
    required this.sheet,
  });

  final Animation<double> animation;
  final DuneScene scene;
  final VoidCallback? onDismiss;
  final Widget top;
  final Widget sheet;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final mq = MediaQuery.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: curved,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDismiss,
            child: SizedBox(
              width: mq.size.width,
              height: mq.size.height,
              child: DuneBackdrop(scene: scene),
            ),
          ),
        ),
        FadeTransition(opacity: curved, child: top),
        SlideTransition(
          position: curved.drive(
            Tween(begin: const Offset(0, 1), end: Offset.zero),
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
              child: sheet,
            ),
          ),
        ),
      ],
    );
  }
}

/// Tombol bulat 46 di kepala lembar.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 46,
    this.keyName,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final Key? keyName;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      enabled: onTap != null,
      child: DunePress(
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.tick();
                onTap!();
              },
        child: DecoratedBox(
          key: keyName,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: tokens.controlRim),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.glassTop, tokens.panelBottom],
            ),
          ),
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              icon,
              size: 20,
              color: tokens.text.withValues(alpha: onTap == null ? 0.4 : 1),
            ),
          ),
        ),
      ),
    );
  }
}

/// Persen di dalam air, mengikuti isi yang sedang tampil.
class _Percent extends StatelessWidget {
  const _Percent({required this.level});

  final ValueListenable<double> level;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return IgnorePointer(
      child: ValueListenableBuilder<double>(
        valueListenable: level,
        builder: (context, value, _) => Center(
          child: Text(
            '${(value * 100).round()}%',
            style: DuneText.amount(
              context,
              size: 40,
              color: tokens.text,
            ).copyWith(letterSpacing: -1.2, height: 1.55),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// L21 Setor atau ambil
// ---------------------------------------------------------------------------

/// Lembar setor atau ambil (L21). Mengembalikan true bila tujuan baru saja
/// mencapai target.
Future<bool?> showDuneGoalDeposit(BuildContext context, SavingsGoal goal) {
  final model = _DepositModel(goal);
  return _showDuneFull<bool>(
    context,
    top: (routeContext) => _DepositTop(goal: goal, model: model),
    sheet: (routeContext) => _DepositSheet(goal: goal, model: model),
  ).whenComplete(model.dispose);
}

/// Keadaan bersama bagian atas layar (bejana peraga) dan lembar: isi yang
/// sedang tampil, isi yang dituju, dan kunci bejana untuk memberinya tetes.
class _DepositModel {
  _DepositModel(SavingsGoal goal)
    : level = ValueNotifier<double>(goal.progress),
      target = ValueNotifier<double>(goal.progress);

  final ValueNotifier<double> level;
  final ValueNotifier<double> target;
  final vessel = GlobalKey<DuneVesselState>();

  void dispose() {
    level.dispose();
    target.dispose();
  }
}

/// Bejana peraga yang menampilkan hasil sebelum disimpan.
class _DepositTop extends StatelessWidget {
  const _DepositTop({required this.goal, required this.model});

  final SavingsGoal goal;
  final _DepositModel model;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final width = mq.size.width;
    return Stack(
      children: [
        Positioned(
          left: (width - 212) / 2,
          top: 364 + inset,
          child: const DuneVesselShadow(width: 212, height: 34),
        ),
        Positioned(
          left: (width - 200) / 2,
          top: 64 + inset,
          child: ValueListenableBuilder<double>(
            valueListenable: model.target,
            builder: (context, target, _) => DuneVessel(
              key: model.vessel,
              level: model.level,
              value: target,
              width: 200,
              interactive: true,
              rippleOnEnter: true,
              semanticLabel: 'Tabungan terisi @percent persen'.trParams({
                'percent': (target * 100).round().toString(),
              }),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 182 + inset,
          height: 62,
          child: _Percent(level: model.level),
        ),
      ],
    );
  }
}

class _DepositSheet extends StatefulWidget {
  const _DepositSheet({required this.goal, required this.model});

  final SavingsGoal goal;
  final _DepositModel model;

  @override
  State<_DepositSheet> createState() => _DepositSheetState();
}

class _DepositSheetState extends State<_DepositSheet>
    with SingleTickerProviderStateMixin {
  static const _step = 100000;

  final _amount = TextEditingController(text: '');
  final _focus = FocusNode();
  late final AnimationController _kick = AnimationController.unbounded(
    vsync: this,
  );
  bool _withdraw = false;
  String? _note;
  bool _noteWarn = false;
  bool _saving = false;
  bool _done = false;

  SavingsGoal get goal => widget.goal;

  int get _limit => _withdraw ? goal.savedAmount : goal.remaining;

  int get _value => goalDigits(_amount.text);

  @override
  void initState() {
    super.initState();
    final start = math.min(800000, _limit);
    if (start > 0) _setText(start);
    // Pemberitahuan ke bejana peraga tidak boleh terjadi saat membangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _focus.dispose();
    _kick.dispose();
    super.dispose();
  }

  void _setText(int value) {
    final text = value == 0 ? '' : formatIdrPlain(value);
    _amount.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Memperbarui keterangan dan isi bejana peraga dari [_value].
  void _refresh({bool clamped = false}) {
    final v = _value;
    final next = goal.savedAmount + (_withdraw ? -v : v);
    widget.model.target.value =
        (goal.targetAmount <= 0 ? 0.0 : next / goal.targetAmount).clamp(
          0.0,
          1.0,
        );
    setState(() {
      _noteWarn = clamped;
      if (clamped) {
        _note = _withdraw
            ? 'Berhenti di @amount, isinya segitu'.trParams({
                'amount': formatIdr(_limit),
              })
            : 'Berhenti di @amount, pas targetnya'.trParams({
                'amount': formatIdr(_limit),
              });
      } else if (v == 0) {
        _note = 'Isi jumlahnya dulu'.tr;
      } else if (v == _limit) {
        _note = _withdraw
            ? 'Mengosongkan bejana ini'.tr
            : 'Pas memenuhi target'.tr;
      } else {
        _note = 'Jadi @amount terkumpul'.trParams({'amount': formatIdr(next)});
      }
    });
  }

  void _shake() {
    AppHaptics.lift();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _kick.animateWith(SpringSimulation(DuneSprings.pantul, 1, 0, 0));
  }

  void _apply(int raw) {
    final result = GoalInsight.clampMove(goal, raw, withdraw: _withdraw);
    _setText(result.amount);
    if (result.clamped) _shake();
    _refresh(clamped: result.clamped);
  }

  void _nudge(int delta) {
    final next = (_value + delta).clamp(0, 1 << 40);
    if (delta > 0 && _value >= _limit) _shake();
    _apply(next);
    AppHaptics.tick();
  }

  void _setMode(bool withdraw) {
    if (_withdraw == withdraw) return;
    _withdraw = withdraw;
    _apply(math.min(_value == 0 ? 800000 : _value, _limit));
  }

  Future<void> _save() async {
    if (_saving || _done) return;
    final v = _value;
    if (v <= 0) {
      _shake();
      _refresh();
      return;
    }
    final controller = Get.find<GoalsController>();
    setState(() => _saving = true);
    // Data disimpan lebih dulu, gerak menyusul.
    final reached = await controller.deposit(goal, _withdraw ? -v : v);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _done = true;
    });
    AppHaptics.success();
    final vessel = widget.model.vessel.currentState;
    final navigator = Navigator.of(context);
    if (_withdraw) {
      vessel?.splash(0.5, -120);
    } else {
      vessel?.drop();
    }
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    await Future<void>.delayed(
      reduce ? Duration.zero : const Duration(milliseconds: 900),
    );
    if (navigator.mounted) navigator.pop(reached);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final digitStyle = DuneText.body(
      context,
      size: 38,
      weight: FontWeight.w700,
      color: duneWaterText(tokens),
      height: 1.2,
    ).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      letterSpacing: -1,
    );
    final thumb = tokens.isDay ? const Color(0xF2FFFFFF) : tokens.glassTop;
    return _SheetBase(
      child: DuneSheetSurface(
        translucent: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 3),
              SizedBox(
                height: 46,
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          goal.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DuneText.title(context, size: 22),
                        ),
                      ),
                    ),
                    _RoundButton(
                      icon: DuneIcons.tutup,
                      label: 'Tutup'.tr,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 22,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: formatIdr(goal.savedAmount),
                          style: DuneText.body(
                            context,
                            size: 14.5,
                            weight: FontWeight.w700,
                            color: duneWaterText(tokens),
                          ),
                        ),
                        TextSpan(
                          text:
                              ' ${'dari @target'.trParams({'target': formatIdr(goal.targetAmount)})}',
                          style: DuneText.body(
                            context,
                            size: 14.5,
                            weight: FontWeight.w400,
                            color: tokens.textSoft,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: LiftSegmented<bool>(
                  selected: _withdraw,
                  onChanged: _setMode,
                  padding: 4,
                  containerRadius: 25,
                  containerBorderColor: tokens.panelRim,
                  thumbRadius: 21,
                  thumbBorderColor: tokens.panelRim,
                  minHeight: 42,
                  verticalPadding: 0,
                  labelSize: 14,
                  activeLabelColor: tokens.text,
                  inactiveLabelColor: tokens.textSoft,
                  activeWeight: FontWeight.w800,
                  inactiveWeight: FontWeight.w600,
                  segments: [
                    LiftSegment(value: false, label: 'Setor'.tr, color: thumb),
                    LiftSegment(value: true, label: 'Ambil'.tr, color: thumb),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              SizedBox(
                height: 21,
                child: Center(
                  child: Text(
                    'Jumlah'.tr,
                    style: DuneText.body(
                      context,
                      size: 13.5,
                      weight: FontWeight.w400,
                      color: tokens.textSoft,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 59,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 52),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ExcludeSemantics(
                              child: AnimatedBuilder(
                                animation: _kick,
                                builder: (context, child) => Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.translationValues(
                                    7 * _kick.value,
                                    0,
                                    0,
                                  )..setEntry(0, 1, -0.06 * _kick.value),
                                  child: child,
                                ),
                                child: ValueListenableBuilder<TextEditingValue>(
                                  valueListenable: _amount,
                                  builder: (context, value, _) {
                                    final empty = value.text.isEmpty;
                                    return FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            'Rp',
                                            style: DuneText.body(
                                              context,
                                              size: 38,
                                              weight: FontWeight.w700,
                                              color: duneWaterText(tokens),
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Opacity(
                                            opacity: empty ? 0.4 : 1,
                                            child: RollingText(
                                              empty ? '0' : value.text,
                                              style: digitStyle,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Semantics(
                                textField: true,
                                label: 'Nominal'.tr,
                                child: TextField(
                                  key: const Key('goal-deposit'),
                                  controller: _amount,
                                  focusNode: _focus,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  inputFormatters: [GoalThousandsFormatter()],
                                  showCursor: false,
                                  enableInteractiveSelection: false,
                                  cursorColor: Colors.transparent,
                                  onChanged: (_) {
                                    final raw = _value;
                                    final result = GoalInsight.clampMove(
                                      goal,
                                      raw,
                                      withdraw: _withdraw,
                                    );
                                    if (result.clamped) {
                                      _setText(result.amount);
                                      _shake();
                                    }
                                    _refresh(clamped: result.clamped);
                                  },
                                  style: digitStyle.copyWith(
                                    color: Colors.transparent,
                                  ),
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                    isCollapsed: true,
                                    filled: false,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 0),
                        child: _StepButton(
                          keyName: const Key('goal-step-minus'),
                          label: 'Kurangi 100 ribu'.tr,
                          plus: false,
                          onTap: () => _nudge(-_step),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _StepButton(
                        keyName: const Key('goal-step-plus'),
                        label: 'Tambah 100 ribu'.tr,
                        plus: true,
                        onTap: () => _nudge(_step),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 22,
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _note ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w400,
                        color: _noteWarn ? tokens.accent : tokens.text,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 29),
              DuneButton(
                label: _done
                    ? 'Tersimpan'.tr
                    : (_withdraw
                          ? 'Ambil dari tabungan'.tr
                          : 'Tambah setoran'.tr),
                icon: DuneIcons.centang,
                kind: DuneButtonKind.water,
                loading: _saving,
                onPressed: _done ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.keyName,
    required this.label,
    required this.plus,
    required this.onTap,
  });

  final Key keyName;
  final String label;
  final bool plus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: DunePress(
        onTap: onTap,
        child: DecoratedBox(
          key: keyName,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: tokens.controlRim),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.glassTop, tokens.panelBottom],
            ),
          ),
          child: SizedBox.square(
            dimension: 44,
            child: CustomPaint(
              painter: _PlusMinus(color: tokens.text, plus: plus),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlusMinus extends CustomPainter {
  const _PlusMinus({required this.color, required this.plus});

  final Color color;
  final bool plus;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + const Offset(-7, 0), c + const Offset(7, 0), paint);
    if (plus) {
      canvas.drawLine(c + const Offset(0, -7), c + const Offset(0, 7), paint);
    }
  }

  @override
  bool shouldRepaint(_PlusMinus old) => old.color != color || old.plus != plus;
}

// ---------------------------------------------------------------------------
// L22 Tujuan tercapai
// ---------------------------------------------------------------------------

/// Perayaan tujuan tercapai (L22): bejana 230 penuh, percikan air, nama
/// tujuan, dan tombol Mantap.
Future<void> showDuneGoalReached(BuildContext context, SavingsGoal goal) {
  final dune = Theme.of(context);
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  AppHaptics.success();
  return showGeneralDialog<void>(
    context: context,
    barrierLabel: 'Tutup'.tr,
    barrierColor: Colors.transparent,
    transitionDuration: reduce
        ? Duration.zero
        : const Duration(milliseconds: 420),
    pageBuilder: (routeContext, animation, _) => Theme(
      data: dune,
      child: Material(
        type: MaterialType.transparency,
        child: FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: _ReachedPage(goal: goal),
        ),
      ),
    ),
  );
}

/// Gurun malam penuh di belakang bejana, bukan yang buram.
const _reachedScene = DuneScene(
  art: DuneArt.desertNight,
  width: 470,
  dx: -40,
  dy: -60,
  stops: [0.0, 0.14, 0.5, 0.66, 0.8],
  alphas: [0.4, 0.0, 0.0, 0.2, 0.95],
  tintRgb: [12, 10, 16],
);

class _ReachedPage extends StatefulWidget {
  const _ReachedPage({required this.goal});

  final SavingsGoal goal;

  @override
  State<_ReachedPage> createState() => _ReachedPageState();
}

class _ReachedPageState extends State<_ReachedPage> {
  final _vessel = GlobalKey<DuneVesselState>();
  bool _started = false;
  bool _splash = false;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return;
    // Bejana mulai dari 72%, tetes jatuh, lalu penuh dan memercik.
    _timer = Timer(const Duration(milliseconds: 450), () {
      final vessel = _vessel.currentState;
      if (!mounted || vessel == null) return;
      vessel.drop(
        onLanded: () {
          vessel.setLevel(1);
          _timer = Timer(const Duration(milliseconds: 500), () {
            if (mounted) setState(() => _splash = true);
          });
        },
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final mq = MediaQuery.of(context);
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final width = mq.size.width;
    final goal = widget.goal;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bottom = math.max(88.0, mq.viewPadding.bottom + 40);
    return Stack(
      fit: StackFit.expand,
      children: [
        SizedBox(
          width: width,
          height: mq.size.height,
          child: const DuneBackdrop(scene: _reachedScene),
        ),
        if (!tokens.isDay)
          Positioned(
            left: 0,
            right: 0,
            top: 40 + inset,
            height: 520,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, 0.05),
                    radius: 0.62,
                    colors: [
                      const Color(0xFF5AB4E8).withValues(alpha: 0.2),
                      const Color(0xFF5AB4E8).withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: (width - 242) / 2,
          top: 451 + inset,
          child: const DuneVesselShadow(width: 242, height: 34),
        ),
        Positioned(
          left: (width - 230) / 2,
          top: 106 + inset,
          child: DuneVessel(
            key: _vessel,
            value: reduce ? 1 : 1,
            initial: reduce ? 1 : 0.72,
            width: 230,
            interactive: true,
            semanticLabel: 'Tabungan terisi @percent persen'.trParams({
              'percent': '100',
            }),
          ),
        ),
        if (_splash)
          Positioned(
            left: 0,
            right: 0,
            top: 106 + inset,
            height: 392,
            child: const IgnorePointer(child: _Sparkles()),
          ),
        Positioned(
          left: 24,
          right: 24,
          top: 654 + inset,
          child: Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              '@name tercapai!'.trParams({'name': goal.name}),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: DuneText.title(
                context,
                size: 34,
              ).copyWith(height: 1.1, letterSpacing: -0.7),
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          top: 704 + inset,
          child: Text(
            'Target @amount sudah terkumpul.'.trParams({
              'amount': formatIdr(goal.targetAmount),
            }),
            textAlign: TextAlign.center,
            style: DuneText.body(
              context,
              size: 15.5,
              weight: FontWeight.w400,
              color: tokens.isDay
                  ? const Color(0xFF432E1E)
                  : const Color(0xFFC9D6E2),
              height: 1.5,
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: bottom - 48,
          child: DuneButton(
            label: 'Mantap'.tr,
            kind: DuneButtonKind.water,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}

/// Percikan air sekali jalan di atas bejana penuh: 34 butir yang naik lalu
/// jatuh dan memudar.
class _Sparkles extends StatefulWidget {
  const _Sparkles();

  @override
  State<_Sparkles> createState() => _SparklesState();
}

class _SparklesState extends State<_Sparkles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();
  final _random = math.Random(11);
  late final List<({double a, double speed, double size, int color})> _grains =
      [
        for (var i = 0; i < 34; i++)
          (
            a: -math.pi / 2 + (_random.nextDouble() - 0.5) * 2.2,
            speed: 120 + _random.nextDouble() * 170,
            size: 2 + _random.nextDouble() * 3,
            color: i % 3,
          ),
      ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        painter: _SparklePainter(
          t: _controller.value,
          grains: _grains,
          colors: [tokens.earn, const Color(0xFFD9F2FA), tokens.gold],
        ),
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter({
    required this.t,
    required this.grains,
    required this.colors,
  });

  final double t;
  final List<({double a, double speed, double size, int color})> grains;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, 74);
    final seconds = t * 1.4;
    for (final g in grains) {
      final dx = math.cos(g.a) * g.speed * seconds;
      final dy = math.sin(g.a) * g.speed * seconds + 420 * seconds * seconds;
      canvas.drawCircle(
        origin + Offset(dx, dy),
        g.size,
        Paint()..color = colors[g.color].withValues(alpha: 1 - t),
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}

// ---------------------------------------------------------------------------
// L23 Tujuan baru
// ---------------------------------------------------------------------------

/// Lembar tujuan baru atau ubah tujuan (L23). Mengembalikan true bila
/// tersimpan.
Future<bool> showDuneGoalForm(BuildContext context, {SavingsGoal? goal}) async {
  final saved = await _showDuneFull<bool>(
    context,
    top: (routeContext) {
      final mq = MediaQuery.of(routeContext);
      final inset = math.max(0.0, mq.viewPadding.top - 44);
      final width = mq.size.width;
      return Stack(
        children: [
          Positioned(
            left: (width - 136) / 2,
            top: 232 + inset,
            child: const DuneVesselShadow(width: 136, height: 34),
          ),
          Positioned(
            left: (width - 124) / 2,
            top: 46 + inset,
            child: _FormVessel(goal: goal),
          ),
        ],
      );
    },
    sheet: (routeContext) => _FormSheet(goal: goal),
  );
  return saved == true;
}

/// Bejana kecil di atas lembar form: kosong lalu terisi setetes.
class _FormVessel extends StatefulWidget {
  const _FormVessel({required this.goal});

  final SavingsGoal? goal;

  @override
  State<_FormVessel> createState() => _FormVesselState();
}

class _FormVesselState extends State<_FormVessel> {
  final _key = GlobalKey<DuneVesselState>();
  late double _value = widget.goal?.progress ?? 0;
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.goal != null) return;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _value = 0.06;
      return;
    }
    _timer = Timer(const Duration(milliseconds: 400), () {
      _key.currentState?.drop(
        onLanded: () {
          if (mounted) setState(() => _value = 0.06);
        },
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DuneVessel(
    key: _key,
    value: _value,
    width: 124,
    interactive: true,
    semanticLabel: 'Tabungan terisi @percent persen'.trParams({
      'percent': (_value * 100).round().toString(),
    }),
  );
}

class _FormSheet extends StatefulWidget {
  const _FormSheet({required this.goal});

  final SavingsGoal? goal;

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  late final _name = TextEditingController(text: widget.goal?.name ?? '');
  late final _target = TextEditingController(
    text: widget.goal == null ? '' : formatIdrPlain(widget.goal!.targetAmount),
  );
  late final _saved = TextEditingController(
    text: widget.goal == null || widget.goal!.savedAmount == 0
        ? ''
        : formatIdrPlain(widget.goal!.savedAmount),
  );
  late String _emoji = widget.goal?.emoji ?? DuneGoalIcons.options.first.$1;
  late DateTime? _date = widget.goal?.targetDate;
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
    final target = goalDigits(_target.text);
    final saved = goalDigits(_saved.text);
    final problem = GoalFormRules.validate(
      name: name,
      target: target,
      saved: saved,
    );
    if (problem != null) {
      AppHaptics.warn();
      setState(() => _error = problem.tr);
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
      savedAmount: saved,
      targetDate: _date,
      clearTargetDate: _date == null,
    );
    final ok = await Get.find<GoalsController>().save(goal);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop(true);
  }

  Widget _icon(int index, DuneTokens tokens) {
    final option = DuneGoalIcons.options[index];
    final selected = option.$1 == _emoji;
    return Semantics(
      button: true,
      selected: selected,
      label: option.$3.tr,
      excludeSemantics: true,
      child: DunePress(
        onTap: () {
          if (_emoji != option.$1) AppHaptics.tick();
          setState(() => _emoji = option.$1);
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
              ? Duration.zero
              : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.lerp(
                tokens.panelTop,
                tokens.earn.withValues(alpha: 0.18),
                t,
              ),
              border: Border.all(
                color: Color.lerp(tokens.controlRim, tokens.earn, t)!,
                width: 1 + t,
              ),
            ),
            child: SizedBox.square(
              dimension: 52,
              child: Icon(
                option.$2,
                size: 24,
                color: Color.lerp(tokens.textSoft, tokens.earn, t),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final known = DuneGoalIcons.iconFor(_emoji) != null;
    return _SheetBase(
      child: DuneSheetSurface(
        translucent: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 46,
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          widget.goal == null
                              ? 'Tujuan baru'.tr
                              : 'Edit tujuan'.tr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DuneText.title(context, size: 22),
                        ),
                      ),
                    ),
                    _RoundButton(
                      icon: DuneIcons.tutup,
                      label: 'Tutup'.tr,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 17),
              // Ikon garis, lima kolom. Emoji lama yang bukan pilihan tetap
              // tampil dan ikut tersimpan sampai pengguna memilih ikon.
              if (!known)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Center(
                    child: Text(_emoji, style: const TextStyle(fontSize: 28)),
                  ),
                ),
              for (var row = 0; row < 2; row++) ...[
                if (row > 0) const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var col = 0; col < 5; col++)
                      SizedBox(
                        width: 70,
                        child: Center(child: _icon(row * 5 + col, tokens)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 21),
              _Field(
                label: 'Nama tujuan'.tr,
                child: TextField(
                  key: const Key('goal-name'),
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  cursorColor: tokens.accent,
                  style: _fieldStyle(context),
                  decoration: _bare(),
                ),
              ),
              const SizedBox(height: 10),
              _Field(
                label: 'Target'.tr,
                child: TextField(
                  key: const Key('goal-target'),
                  controller: _target,
                  keyboardType: TextInputType.number,
                  inputFormatters: [GoalThousandsFormatter()],
                  cursorColor: tokens.accent,
                  style: _fieldStyle(context),
                  decoration: _bare(prefix: 'Rp '),
                ),
              ),
              const SizedBox(height: 10),
              _Field(
                label: 'Sudah terkumpul (opsional)'.tr,
                child: TextField(
                  key: const Key('goal-saved'),
                  controller: _saved,
                  keyboardType: TextInputType.number,
                  inputFormatters: [GoalThousandsFormatter()],
                  cursorColor: tokens.accent,
                  style: _fieldStyle(context),
                  decoration: _bare(prefix: 'Rp '),
                ),
              ),
              const SizedBox(height: 10),
              Semantics(
                button: true,
                label: 'Target tanggal (opsional)'.tr,
                value: _date == null ? null : DateLabel.day(_date!),
                excludeSemantics: true,
                child: DunePress(
                  onTap: _pickDate,
                  child: _Field(
                    label: 'Target tanggal (opsional)'.tr,
                    icon: DuneIcons.kalender,
                    trailing: _date == null
                        ? null
                        : GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _date = null),
                            child: Semantics(
                              button: true,
                              label: 'Hapus tanggal'.tr,
                              child: SizedBox.square(
                                dimension: 44,
                                child: Icon(
                                  DuneIcons.tutup,
                                  size: 18,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ),
                          ),
                    child: Text(
                      _date == null ? '' : DateLabel.day(_date!),
                      style: _fieldStyle(context),
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: DuneText.body(
                      context,
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: tokens.accent,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              DuneButton(
                label: widget.goal == null
                    ? 'Simpan tujuan'.tr
                    : 'Simpan perubahan'.tr,
                icon: DuneIcons.centang,
                kind: DuneButtonKind.water,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _fieldStyle(BuildContext context) =>
      DuneText.body(context, size: 16, weight: FontWeight.w600, height: 1.25);

  InputDecoration _bare({String? prefix}) => InputDecoration(
    prefixText: prefix,
    prefixStyle: _fieldStyle(context),
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    isCollapsed: true,
    filled: false,
    contentPadding: EdgeInsets.zero,
  );
}

/// Kotak isian bertulisan kecil di atas nilainya (54 tinggi, radius 18).
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.icon,
    this.trailing,
  });

  final String label;
  final Widget child;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: tokens.panelTop,
        border: Border.all(color: tokens.controlRim),
      ),
      child: SizedBox(
        height: 54,
        child: Row(
          children: [
            SizedBox(
              width: icon == null ? 16 : 47,
              child: icon == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(left: 11),
                      child: Icon(icon, size: 20, color: tokens.textSoft),
                    ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.body(
                      context,
                      size: 12,
                      weight: FontWeight.w400,
                      color: tokens.textMuted,
                      height: 1.55,
                    ),
                  ),
                  SizedBox(height: 24, child: child),
                ],
              ),
            ),
            if (trailing != null) trailing! else const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dial persen sisihkan dan riwayat
// ---------------------------------------------------------------------------

/// Lembar dial persen sisihkan (W06 `dial`), dibuka dari kalimat saran di
/// kartu tujuan. Menyimpan `monthlyPercent`; hanya rencana, uang tidak
/// berpindah sendiri.
Future<void> showDuneGoalPlanSheet(BuildContext context, SavingsGoal goal) {
  return showSkinSheet<void>(context, (sheetContext) => _PlanSheet(goal: goal));
}

class _PlanSheet extends StatefulWidget {
  const _PlanSheet({required this.goal});

  final SavingsGoal goal;

  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<_PlanSheet> {
  late int _percent = widget.goal.monthlyPercent ?? 16;

  int? get _plan {
    final controller = Get.find<GoalsController>();
    return monthlyPlan(
      percent: _percent,
      lastIncomes: controller.monthlyIncomes.toList(),
    );
  }

  Future<void> _apply(int? percent) async {
    final controller = Get.find<GoalsController>();
    final goal = widget.goal.copyWith(
      monthlyPercent: percent,
      clearMonthlyPercent: percent == null,
    );
    final ok = await controller.save(goal);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (ok) {
      AppToast.show(
        title: percent == null ? 'Rencana dihapus'.tr : 'Rencana disimpan'.tr,
        message: percent == null
            ? widget.goal.name
            : '@percent% dari pemasukan tiap bulan'.trParams({
                'percent': '$percent',
              }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final plan = _plan;
    final months = plan == null
        ? null
        : GoalInsight.monthsToFinish(widget.goal, plan);
    final summary = plan == null
        ? '@percent% pemasukan · belum ada pemasukan untuk dihitung'.trParams({
            'percent': '$_percent',
          })
        : months == null
        ? 'Targetnya sudah penuh.'.tr
        : '@name penuh sekitar @count bulan lagi'.trParams({
            'name': widget.goal.name,
            'count': '$months',
          });
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Sisihkan tiap bulan'.tr,
              textAlign: TextAlign.center,
              style: DuneText.title(context, size: 22),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            summary,
            textAlign: TextAlign.center,
            style: DuneText.body(
              context,
              size: 14,
              color: tokens.textSoft,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: DuneDial(
              key: const Key('goal-plan'),
              value: _percent,
              semanticLabel: 'Persen pemasukan yang disisihkan'.tr,
              title: '$_percent%',
              subtitle: plan == null ? null : formatIdr(plan),
              onChanged: (v) => setState(() => _percent = v),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hanya rencana; uang tidak berpindah sendiri.'.tr,
            textAlign: TextAlign.center,
            style: DuneText.body(
              context,
              size: 12,
              color: tokens.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DuneButton(
                  label: widget.goal.monthlyPercent == null
                      ? 'Batal'.tr
                      : 'Tanpa rencana'.tr,
                  kind: DuneButtonKind.ghost,
                  onPressed: () => widget.goal.monthlyPercent == null
                      ? Navigator.of(context).pop()
                      : _apply(null),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DuneButton(
                  label: 'Pakai'.tr,
                  kind: DuneButtonKind.water,
                  onPressed: () => _apply(_percent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Riwayat setoran satu tujuan, terbaru dulu.
Future<void> showDuneGoalHistorySheet(BuildContext context, SavingsGoal goal) {
  return showSkinSheet<void>(
    context,
    (sheetContext) => _HistorySheet(goal: goal),
  );
}

class _HistorySheet extends StatelessWidget {
  const _HistorySheet({required this.goal});

  final SavingsGoal goal;

  String _label(GoalEntry entry) => switch (entry.kind) {
    GoalEntryKind.opening => 'Saldo awal'.tr,
    GoalEntryKind.adjust => 'Disesuaikan'.tr,
    GoalEntryKind.move => entry.amount >= 0 ? 'Setor'.tr : 'Ambil'.tr,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                '${'Riwayat'.tr} · ${goal.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.title(context, size: 22),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: FutureBuilder<List<GoalEntry>>(
                future: Get.find<GoalsController>().entriesOf(goal),
                builder: (context, snapshot) {
                  final entries = snapshot.data ?? const <GoalEntry>[];
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (entries.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'Belum ada setoran'.tr,
                        textAlign: TextAlign.center,
                        style: DuneText.body(context, color: tokens.textMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: tokens.hairline),
                    itemBuilder: (context, i) {
                      final entry = entries[i];
                      final plus = entry.amount >= 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${_label(entry)} · ${DateLabel.day(entry.createdAt.toLocal())}',
                                style: DuneText.body(
                                  context,
                                  size: 14,
                                  color: tokens.textSoft,
                                ),
                              ),
                            ),
                            Text(
                              '${plus ? '+' : '−'}${formatIdr(entry.amount.abs())}',
                              style: DuneText.amount(
                                context,
                                size: 15,
                                color: plus ? tokens.earn : tokens.text,
                              ).copyWith(letterSpacing: 0),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bulan dan tahun untuk [date], mis. "Juni 2027".
String duneMonthYear(DateTime date) =>
    '${AppLanguage.monthLong(date.month)} ${date.year}';
