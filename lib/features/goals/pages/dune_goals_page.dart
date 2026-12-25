import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_vessel.dart';
import '../controllers/goals_controller.dart';
import '../models/goal_entry.dart';
import '../models/savings_goal.dart';
import '../services/goal_insight.dart';
import '../widgets/dune_goal_sheets.dart';
import '../widgets/goal_sheets.dart';

/// Tabungan bertema Dune (L20, L63). Datanya sama dengan tampilan klasik
/// (`GoalsController`); yang berbeda hanya tata letak dan geraknya: satu bejana
/// besar per tujuan yang digeser, kartu rincian yang bisa dibalik, dan tumpukan
/// tujuan yang mengipas. Posisi mengikuti prototipe (bingkai 390 × 844).
class DuneGoalsPage extends StatefulWidget {
  const DuneGoalsPage({super.key});

  @override
  State<DuneGoalsPage> createState() => _DuneGoalsPageState();
}

class _DuneGoalsPageState extends State<DuneGoalsPage> {
  GoalsController get _controller => Get.find<GoalsController>();

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            width: mq.size.width,
            height: mq.size.height,
            child: const DuneBackdrop(scene: DuneScene.tabungan),
          ),
          Obx(() => _body(context, inset)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, double inset) {
    final state = _controller.state.value;
    switch (state.status) {
      case ResourceStatus.idle:
      case ResourceStatus.loading:
        return _Frame(
          inset: inset,
          showAdd: false,
          child: const ListSkeleton(),
        );
      case ResourceStatus.error:
        return _Frame(
          inset: inset,
          showAdd: false,
          child: Center(
            child: DuneMessage(
              icon: DuneIcons.peringatan,
              title: state.message ?? 'Gagal memuat tabungan.'.tr,
              action: DuneButton(
                label: 'Coba lagi'.tr,
                onPressed: _controller.load,
              ),
            ),
          ),
        );
      case ResourceStatus.empty:
        return _Frame(
          inset: inset,
          showAdd: false,
          child: _EmptyView(
            inset: inset,
            onCreate: () => showGoalFormSheet(context),
          ),
        );
      case ResourceStatus.success:
        final goals = _controller.goals;
        final plans = {for (final g in goals) g.id: _controller.planFor(g)};
        return _Frame(
          inset: inset,
          showAdd: true,
          child: _GoalsView(
            key: const ValueKey('dune-goals-view'),
            goals: goals,
            plans: plans,
            inset: inset,
            controller: _controller,
          ),
        );
    }
  }
}

/// Kepala halaman: kembali, judul, dan tombol tujuan baru. Isinya diletakkan
/// di bawahnya dengan koordinat bingkai prototipe.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.inset,
    required this.showAdd,
    required this.child,
  });

  final double inset;
  final bool showAdd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          left: 8,
          top: 48 + inset,
          child: IconButton(
            tooltip: 'Kembali'.tr,
            onPressed: Get.back,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(DuneIcons.kembali, size: 22, color: tokens.text),
          ),
        ),
        Positioned(
          left: 62,
          top: 57 + inset,
          right: 70,
          child: Semantics(
            header: true,
            child: Text(
              'Tabungan'.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DuneText.title(context),
            ),
          ),
        ),
        if (showAdd)
          Positioned(
            right: 20,
            top: 48 + inset,
            child: DuneIconButton(
              icon: DuneIcons.tambah,
              label: 'Tujuan baru'.tr,
              onPressed: () => showGoalFormSheet(context),
            ),
          ),
      ],
    );
  }
}

/// L63: belum ada tujuan. Koin mengalir ke bejana sekali saja, lalu airnya
/// naik sampai 30%.
class _EmptyView extends StatefulWidget {
  const _EmptyView({required this.inset, required this.onCreate});

  final double inset;
  final VoidCallback onCreate;

  @override
  State<_EmptyView> createState() => _EmptyViewState();
}

class _EmptyViewState extends State<_EmptyView> {
  static bool _played = false;
  final _vessel = GlobalKey<DuneVesselState>();
  double _fill = 0;
  bool _flowing = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce || _played) {
      // Versi diam: bejana terisi 30%, tanpa koin.
      _fill = 0.3;
      return;
    }
    _played = true;
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _flowing = true);
    });
  }

  void _coin() {
    if (!mounted) return;
    setState(() => _fill = math.min(0.3, _fill + 0.024));
    _vessel.currentState?.splash(0.5, 70);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final inset = widget.inset;
    final width = MediaQuery.sizeOf(context).width;
    final left = (width - 210) / 2;
    return Stack(
      children: [
        Positioned(
          left: (width - 222) / 2,
          top: 435 + inset,
          child: const DuneVesselShadow(width: 222),
        ),
        Positioned(
          left: left,
          top: 120 + inset,
          child: DuneVessel(
            key: _vessel,
            value: _fill,
            width: 210,
            interactive: true,
            semanticLabel: 'Tabungan terisi @percent persen'.trParams({
              'percent': (_fill * 100).round().toString(),
            }),
          ),
        ),
        if (_flowing)
          Positioned(
            left: (width - 390) / 2,
            top: 120 + inset,
            child: DuneCoinFlow(
              onCoin: _coin,
              onDone: () {
                if (mounted) setState(() => _flowing = false);
              },
            ),
          ),
        Positioned(
          left: 32,
          right: 32,
          top: 520 + inset,
          child: Semantics(
            header: true,
            child: Text(
              'Belum ada tujuan tabungan'.tr,
              textAlign: TextAlign.center,
              style: DuneText.title(context, size: 26).copyWith(height: 1.18),
            ),
          ),
        ),
        Positioned(
          left: 50,
          right: 50,
          top: 591 + inset,
          child: Text(
            'Tabung untuk sesuatu dan lihat progresnya di sini.'.tr,
            textAlign: TextAlign.center,
            style: DuneText.body(
              context,
              size: 15,
              color: tokens.textSoft,
              height: 1.5,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 660 + inset,
          child: Center(
            child: SizedBox(
              width: 169,
              child: DuneButton(
                label: 'Buat tujuan'.tr,
                icon: DuneIcons.tambah,
                kind: DuneButtonKind.water,
                onPressed: widget.onCreate,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// L20: bejana per tujuan, kartu rincian, dan tombol di bawah.
class _GoalsView extends StatefulWidget {
  const _GoalsView({
    super.key,
    required this.goals,
    required this.plans,
    required this.inset,
    required this.controller,
  });

  final List<SavingsGoal> goals;
  final Map<int?, int?> plans;
  final double inset;
  final GoalsController controller;

  @override
  State<_GoalsView> createState() => _GoalsViewState();
}

class _GoalsViewState extends State<_GoalsView> with TickerProviderStateMixin {
  /// Jarak antar bejana dan skala tetangga (prototipe).
  static const _gap = 196.0;

  /// Posisi tengah yang sedang dipilih: indeks, dipegas ke bilangan bulat.
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
  );

  /// Kartu: 0 depan, 1 belakang (dipegas).
  late final AnimationController _flip = AnimationController.unbounded(
    vsync: this,
  );

  /// Kipas terbuka (0-1).
  late final AnimationController _fan = AnimationController.unbounded(
    vsync: this,
  );

  final _levels = <int?, ValueNotifier<double>>{};
  final _vessels = <int?, GlobalKey<DuneVesselState>>{};
  int? _selectedId;
  int _index = 0;
  bool _fanOpen = false;
  bool _flipped = false;
  double _dragStart = 0;
  double _dragDx = 0;
  Future<List<GoalEntry>>? _entries;
  int? _entriesFor;
  DateTime? _entriesStamp;

  List<SavingsGoal> get _goals => widget.goals;

  SavingsGoal get _goal => _goals[_index.clamp(0, _goals.length - 1)];

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    _selectedId = _goals.first.id;
    _sync();
  }

  void _sync({bool resetPosition = true}) {
    for (final goal in _goals) {
      _levels.putIfAbsent(goal.id, () => ValueNotifier(goal.progress));
      _vessels.putIfAbsent(goal.id, () => GlobalKey<DuneVesselState>());
    }
    final before = _index;
    final at = _goals.indexWhere((g) => g.id == _selectedId);
    _index = at < 0 ? math.min(_index, _goals.length - 1) : at;
    _selectedId = _goal.id;
    if (resetPosition || before != _index) _pos.value = _index.toDouble();
  }

  @override
  void didUpdateWidget(_GoalsView old) {
    super.didUpdateWidget(old);
    final stamp = _goal.updatedAt;
    _sync(resetPosition: false);
    if (_goal.id != _entriesFor || _entriesStamp != stamp) _entries = null;
  }

  @override
  void dispose() {
    _pos.dispose();
    _flip.dispose();
    _fan.dispose();
    for (final level in _levels.values) {
      level.dispose();
    }
    super.dispose();
  }

  Future<List<GoalEntry>> _entriesOfGoal() {
    if (_entries == null || _entriesFor != _goal.id) {
      _entriesFor = _goal.id;
      _entriesStamp = _goal.updatedAt;
      _entries = widget.controller.entriesOf(_goal);
    }
    return _entries!;
  }

  void _springPos(double target, [double velocity = 0]) {
    if (_reduce) {
      _pos.value = target;
      return;
    }
    _pos.animateWith(
      SpringSimulation(DuneSprings.lentur, _pos.value, target, velocity),
    );
  }

  void _choose(int index, [double velocity = 0]) {
    index = index.clamp(0, _goals.length - 1);
    if (index != _index) {
      AppHaptics.tick();
      if (_flipped) _setFlipped(false);
      setState(() {
        _index = index;
        _selectedId = _goal.id;
        _entries = null;
      });
    }
    _springPos(index.toDouble(), velocity);
  }

  void _setFlipped(bool value) {
    if (_flipped == value) return;
    _flipped = value;
    AppHaptics.tick();
    final target = value ? 1.0 : 0.0;
    if (_reduce) {
      _flip.value = target;
    } else {
      _flip.animateWith(
        SpringSimulation(
          DuneSprings.lentur,
          _flip.value,
          target,
          _flip.velocity,
        ),
      );
    }
    setState(() {});
  }

  void _setFan(bool open) {
    if (_fanOpen == open) return;
    AppHaptics.lift();
    setState(() => _fanOpen = open);
    final target = open ? 1.0 : 0.0;
    if (_reduce) {
      _fan.value = target;
    } else {
      _fan.animateWith(
        SpringSimulation(
          open ? DuneSprings.lentur : DuneSprings.halus,
          _fan.value,
          target,
          _fan.velocity,
        ),
      );
    }
  }

  void _dragStarted(DragStartDetails d) {
    _pos.stop();
    _dragStart = _pos.value;
    _dragDx = 0;
  }

  void _dragUpdated(DragUpdateDetails d) {
    _dragDx += d.delta.dx;
    var q = _dragStart - _dragDx / _gap;
    final last = (_goals.length - 1).toDouble();
    if (q < 0) q = q / 3;
    if (q > last) q = last + (q - last) / 3;
    _pos.value = q;
    final push = (d.delta.dx * 0.8).clamp(-22.0, 22.0);
    for (final goal in _goals) {
      _vessels[goal.id]?.currentState?.splash(0.5, push);
    }
  }

  void _dragEnded(DragEndDetails d) {
    final vx = d.velocity.pixelsPerSecond.dx;
    _choose((_pos.value - vx / _gap * 0.16).round(), -vx / _gap);
  }

  Future<void> _deposit() async {
    final goal = _goal;
    if (goal.isReached) {
      await showGoalReachedDialog(context, goal);
      return;
    }
    AppHaptics.tick();
    await showGoalDepositSheet(context, goal);
  }

  Future<void> _menu(SavingsGoal goal) async {
    AppHaptics.lift();
    final action = await showDuneGoalMenu(context, goal);
    if (!mounted) return;
    if (action == DuneGoalAction.edit) {
      await showGoalFormSheet(context, goal: goal);
    } else if (action == DuneGoalAction.delete) {
      final id = goal.id;
      if (id == null) return;
      final ok = await widget.controller.delete(id);
      if (ok) showGoalDeletedToast(widget.controller, goal);
    }
  }

  Future<void> _planDial() async {
    final goal = _goal;
    if (goal.isReached) {
      await showGoalReachedDialog(context, goal);
      return;
    }
    await showDuneGoalPlanSheet(context, goal);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final inset = widget.inset;
    final goals = _goals;
    final total = widget.controller.totalSaved;
    final bottom = math.max(40.0, MediaQuery.viewPaddingOf(context).bottom + 16);
    final goal = _goal;
    final single = goals.length == 1;
    return Stack(
      children: [
        // Total semua bejana dan Lihat semua.
        Positioned(
          left: 0,
          right: 0,
          top: 102 + inset,
          height: 44,
          child: AnimatedBuilder(
            animation: _fan,
            builder: (context, _) => _TotalRow(
              total: total,
              count: goals.length,
              open: _fanOpen,
              showToggle: !single,
              onToggle: () => _setFan(!_fanOpen),
            ),
          ),
        ),
        // Bayangan di lantai.
        Positioned(
          left: (width - 220) / 2,
          top: 452 + inset,
          child: AnimatedBuilder(
            animation: _fan,
            builder: (context, child) =>
                Opacity(opacity: 1 - 0.84 * _fan.value.clamp(0, 1), child: child),
            child: const DuneVesselShadow(),
          ),
        ),
        // Bejana-bejana.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: _fanOpen || single ? null : _dragStarted,
            onHorizontalDragUpdate: _fanOpen || single ? null : _dragUpdated,
            onHorizontalDragEnd: _fanOpen || single ? null : _dragEnded,
            child: AnimatedBuilder(
              animation: Listenable.merge([_pos, _fan]),
              builder: (context, _) => Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var j = 0; j < goals.length; j++)
                    _positionedVessel(j, width, inset),
                ],
              ),
            ),
          ),
        ),
        // Persen di dalam air.
        Positioned(
          left: 0,
          right: 0,
          top: 264 + inset,
          height: 62,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: Listenable.merge([_pos, _fan]),
              builder: (context, _) {
                final fade =
                    (1 - (_pos.value - _index).abs() * 2.2).clamp(0.0, 1.0) *
                    (1 - _fan.value.clamp(0.0, 1.0));
                return Opacity(
                  opacity: fade,
                  child: ValueListenableBuilder<double>(
                    valueListenable: _levels[goal.id]!,
                    builder: (context, level, _) => Center(
                      child: Text(
                        '${(level * 100).round()}%',
                        style: DuneText.amount(
                          context,
                          size: 40,
                          color: tokens.text,
                        ).copyWith(letterSpacing: -1.2, height: 1.55),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Titik halaman.
        if (!single)
          Positioned(
            left: 0,
            right: 0,
            top: 511.5 + inset,
            height: 7,
            child: AnimatedBuilder(
              animation: Listenable.merge([_pos, _fan]),
              builder: (context, _) => Opacity(
                opacity: 1 - _fan.value.clamp(0.0, 1.0),
                child: _Dots(count: goals.length, position: _pos.value),
              ),
            ),
          ),
        // Kartu rincian (bisa dibalik).
        Positioned(
          left: 24,
          right: 24,
          top: 540 + inset,
          height: 150,
          child: _FlipCard(
            goal: goal,
            plan: widget.plans[goal.id],
            flip: _flip,
            entries: _entriesOfGoal(),
            onFlip: () => _setFlipped(!_flipped),
            onPlan: _planDial,
            onMenu: () => _menu(goal),
          ),
        ),
        // Tombol bawah.
        Positioned(
          left: 24,
          right: 24,
          bottom: bottom,
          child: Row(
            children: [
              SizedBox(
                width: 124,
                child: DuneButton(
                  label: 'Riwayat'.tr,
                  kind: DuneButtonKind.ghost,
                  onPressed: () => showDuneGoalHistorySheet(context, goal),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DuneButton(
                  label: 'Setor'.tr,
                  icon: DuneIcons.tabungan,
                  kind: DuneButtonKind.water,
                  onPressed: _deposit,
                ),
              ),
            ],
          ),
        ),
        // Kipas: semua tujuan dibentang jadi kartu.
        AnimatedBuilder(
          animation: _fan,
          builder: (context, _) {
            if (_fan.value.abs() < 0.01 && !_fanOpen) {
              return const SizedBox.shrink();
            }
            return Positioned.fill(
              child: IgnorePointer(
                ignoring: !_fanOpen,
                child: Stack(
                  children: [
                    for (var i = 0; i < goals.length; i++)
                      _fanCard(i, goals[i], inset),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _positionedVessel(int j, double width, double inset) {
    final goal = _goals[j];
    final d = j - _pos.value;
    final a = d.abs();
    final scale = a < 1
        ? 1 + (0.62 - 1) * a
        : 0.62 + (0.4 - 0.62) * (a - 1).clamp(0.0, 1.0);
    final opacity = a < 1
        ? 1 + (0.55 - 1) * a
        : (0.55 * (2 - a)).clamp(0.0, 1.0);
    final fanFade = 1 - 0.84 * _fan.value.clamp(0.0, 1.0);
    return Positioned(
      left: (width - 200) / 2,
      top: 146 + inset,
      width: 200,
      height: DuneVessel.heightFor(200),
      child: IgnorePointer(
        ignoring: a > 1.5 || _fanOpen,
        child: Opacity(
          opacity: (opacity * fanFade).clamp(0.0, 1.0),
          child: Transform(
            alignment: const Alignment(0, 0.84),
            transform: Matrix4.translationValues(d * _gap, 0, 0)
              ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (j != _index) {
                  _choose(j);
                } else {
                  AppHaptics.tick();
                  _vessels[goal.id]?.currentState?.splash(0.5, 210);
                }
              },
              child: DuneVessel(
                key: _vessels[goal.id],
                level: _levels[goal.id],
                value: goal.progress,
                initial: 0,
                rippleOnEnter: j == _index,
                width: 200,
                semanticLabel: '@name, @percent persen'.trParams({
                  'name': goal.name,
                  'percent': '${goal.percent}',
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fanCard(int i, SavingsGoal goal, double inset) {
    final q = _fan.value;
    final tokens = DuneTokens.of(context);
    final y = 150 + (i * 88 - 150) * q;
    final scale = 0.72 + 0.28 * q;
    final angle = (1 - q) * (i - 1) * 9 * math.pi / 180;
    final opacity = (q * 2).clamp(0.0, 1.0);
    return Positioned(
      left: 24,
      right: 24,
      top: 196 + inset,
      height: 78,
      child: Visibility(
        visible: q > 0.01,
        maintainState: true,
        child: Opacity(
          opacity: opacity,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.translationValues(0, y, 0)
              ..multiply(Matrix4.diagonal3Values(scale, scale, 1))
              ..multiply(Matrix4.rotationZ(angle)),
            child: _FanCard(
              goal: goal,
              selected: i == _index,
              tokens: tokens,
              onTap: () {
                _setFan(false);
                _choose(i);
              },
              onLongPress: () => _menu(goal),
            ),
          ),
        ),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.total,
    required this.count,
    required this.open,
    required this.showToggle,
    required this.onToggle,
  });

  final int total;
  final int count;
  final bool open;
  final bool showToggle;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: formatIdr(total),
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: ' ${'di @count bejana'.trParams({'count': '$count'})}',
                      style: DuneText.body(
                        context,
                        size: 14,
                        color: tokens.textSoft,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                style: DuneText.body(context, size: 14),
              ),
            ),
          ),
          if (showToggle)
            Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: SizedBox(
                  width: 90,
                  height: 44,
                  child: Center(
                    child: Text(
                      open ? 'Tutup'.tr : 'Lihat semua'.tr,
                      style: DuneText.body(
                        context,
                        size: 13.3,
                        weight: FontWeight.w400,
                        color: tokens.text,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.position});

  final int count;
  final double position;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var j = 0; j < count; j++) ...[
          if (j > 0) const SizedBox(width: 7),
          Builder(
            builder: (context) {
              final e = (1 - (j - position).abs()).clamp(0.0, 1.0);
              return Container(
                width: 7 + 13 * e,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: Color.lerp(
                    tokens.text.withValues(alpha: 0.28),
                    tokens.earn,
                    e,
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Satu kartu tujuan di kipas: nama, terkumpul dari target, persen, dan garis
/// progres di dasar kartu.
class _FanCard extends StatelessWidget {
  const _FanCard({
    required this.goal,
    required this.selected,
    required this.tokens,
    required this.onTap,
    required this.onLongPress,
  });

  final SavingsGoal goal;
  final bool selected;
  final DuneTokens tokens;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final fill = Color.alphaBlend(tokens.panelTop, tokens.background);
    return Semantics(
      button: true,
      selected: selected,
      label: '@name, @percent persen'.trParams({
        'name': goal.name,
        'percent': '${goal.percent}',
      }),
      excludeSemantics: true,
      onLongPress: onLongPress,
      child: DunePress(
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: onLongPress,
          child: CustomPaint(
          painter: tokens.isDay
              ? OutsideShadowPainter(
                  radius: 24,
                  shadows: [
                    BoxShadow(color: tokens.panelRing, spreadRadius: 1),
                    BoxShadow(
                      color: tokens.shadow.withValues(alpha: 0.4),
                      blurRadius: 16,
                      spreadRadius: -10,
                      offset: const Offset(0, 8),
                    ),
                  ],
                )
              : null,
          foregroundPainter: _CardRim(
            color: tokens.panelRim,
            radius: 24,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(
              color: fill,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DuneText.body(
                                  context,
                                  size: 16.5,
                                  weight: FontWeight.w600,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '@saved dari @target'.trParams({
                                  'saved': formatIdr(goal.savedAmount),
                                  'target': formatIdr(goal.targetAmount),
                                }),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DuneText.body(
                                  context,
                                  size: 13.5,
                                  color: tokens.textSoft,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${goal.percent}%',
                          style: DuneText.amount(
                            context,
                            size: 18,
                            color: tokens.text,
                          ).copyWith(letterSpacing: -0.3),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    right: 0,
                    height: 4,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: goal.progress,
                      child: ColoredBox(color: tokens.earn),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _CardRim extends CustomPainter {
  const _CardRim({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(0.5),
        Radius.circular(radius),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_CardRim old) =>
      old.color != color || old.radius != radius;
}

/// Kartu rincian: depan (nama, jumlah, saran sisihkan) dan belakang (kurang,
/// setoran terakhir, perkiraan selesai), dibalik dengan ketukan.
class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.goal,
    required this.plan,
    required this.flip,
    required this.entries,
    required this.onFlip,
    required this.onPlan,
    required this.onMenu,
  });

  final SavingsGoal goal;
  final int? plan;
  final AnimationController flip;
  final Future<List<GoalEntry>> entries;
  final VoidCallback onFlip;
  final VoidCallback onPlan;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: flip,
      builder: (context, _) {
        final q = flip.value;
        final angle = q * math.pi;
        final back = ((q % 2) + 2) % 2 > 0.5 && ((q % 2) + 2) % 2 < 1.5;
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 1 / 900)
          ..rotateX(angle);
        return Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: back
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationX(math.pi),
                  child: _CardBack(
                    goal: goal,
                    entries: entries,
                    onTap: onFlip,
                    onLongPress: onMenu,
                  ),
                )
              : _CardFront(
                  goal: goal,
                  plan: plan,
                  onFlip: onFlip,
                  onPlan: onPlan,
                  onMenu: onMenu,
                ),
        );
      },
    );
  }
}

String _targetLabel(SavingsGoal goal) {
  final date = goal.targetDate;
  if (date == null) return 'Tanpa tenggat'.tr;
  return 'Target @month'.trParams({
    'month': '${AppLanguage.monthLong(date.month)} ${date.year}',
  });
}

class _CardFront extends StatelessWidget {
  const _CardFront({
    required this.goal,
    required this.plan,
    required this.onFlip,
    required this.onPlan,
    required this.onMenu,
  });

  final SavingsGoal goal;
  final int? plan;
  final VoidCallback onFlip;
  final VoidCallback onPlan;
  final VoidCallback onMenu;

  /// Kalimat saran di bawah jumlah.
  String get tip {
    if (goal.isReached) return 'Targetnya sudah penuh.'.tr;
    final percent = goal.monthlyPercent;
    if (percent != null && plan != null) {
      return 'Sisihkan @amount per bulan, @percent% dari pemasukan.'.trParams({
        'amount': formatIdr(plan!),
        'percent': '$percent',
      });
    }
    final needed = GoalInsight.monthlyToReachDate(goal, DateTime.now());
    if (needed != null) {
      return 'Sisihkan @amount per bulan supaya tercapai tepat waktu.'
          .trParams({'amount': formatIdr(needed)});
    }
    return 'Atur berapa persen pemasukan yang kamu sisihkan.'.tr;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      hint: 'Balik kartu untuk rincian'.tr,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onFlip,
        onLongPress: onMenu,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.title(context, size: 24).copyWith(
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _targetLabel(goal),
                    style: DuneText.body(
                      context,
                      size: 13,
                      weight: FontWeight.w400,
                      color: tokens.textMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 45,
              height: 34,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatIdr(goal.savedAmount),
                      style: DuneText.body(
                        context,
                        size: 22,
                        weight: FontWeight.w700,
                        color: duneWaterText(tokens, bright: true),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'dari @target'.trParams({
                        'target': formatIdr(goal.targetAmount),
                      }),
                      style: DuneText.body(
                        context,
                        size: 16,
                        weight: FontWeight.w400,
                        color: tokens.textSoft,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 91,
              height: 42,
              child: Semantics(
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onPlan,
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: Text(
                              tip,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DuneText.body(
                                context,
                                size: 14,
                                weight: FontWeight.w400,
                                color: tokens.textSoft,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Icon(
                        DuneIcons.kanan,
                        size: 17,
                        color: tokens.textSoft,
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({
    required this.goal,
    required this.entries,
    required this.onTap,
    required this.onLongPress,
  });

  final SavingsGoal goal;
  final Future<List<GoalEntry>> entries;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      hint: 'Balik kartu ke depan'.tr,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: DunePanel(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: SizedBox.expand(
            child: FutureBuilder<List<GoalEntry>>(
              future: entries,
              builder: (context, snapshot) {
                final list = snapshot.data ?? const <GoalEntry>[];
                final last = GoalInsight.lastMove(list);
                final now = DateTime.now();
                final finish = goal.isReached
                    ? null
                    : goal.targetDate ??
                          GoalInsight.estimateFinish(goal, list, now);
                final rows = <(String, String)>[
                  ('Kurang'.tr, formatIdr(goal.remaining)),
                  (
                    'Setoran terakhir'.tr,
                    last == null
                        ? '-'
                        : '${last.createdAt.toLocal().day} ${AppLanguage.monthLong(last.createdAt.toLocal().month)}',
                  ),
                  if (goal.isReached)
                    ('Perkiraan selesai'.tr, 'Selesai'.tr)
                  else if (finish != null)
                    (
                      'Perkiraan selesai'.tr,
                      '${AppLanguage.monthLong(finish.month)} ${finish.year}',
                    ),
                ];
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            rows[i].$1,
                            style: DuneText.body(
                              context,
                              size: 15,
                              weight: FontWeight.w400,
                              color: tokens.textSoft,
                              height: 1.4,
                            ),
                          ),
                          Text(
                            rows[i].$2,
                            style: DuneText.body(
                              context,
                              size: 15,
                              weight: FontWeight.w700,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Dipakai pemanggil lain untuk mengingatkan bahwa toast tersedia di halaman.
void showGoalDeletedToast(
  GoalsController controller,
  SavingsGoal goal,
) => AppToast.show(
  title: 'Tujuan dihapus'.tr,
  message: '${goal.emoji} ${goal.name}',
  kind: ToastKind.undo,
  actionLabel: 'Urungkan'.tr,
  onAction: () => controller.restore(goal),
  duration: const Duration(seconds: 4),
);
