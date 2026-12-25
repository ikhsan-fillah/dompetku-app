import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/services/appearance_service.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/skin.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_title_bar.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_words.dart';
import '../../../core/widgets/skin_card.dart';
import '../../transaction/widgets/transaction_form_sheet.dart';
import '../controllers/budget_controller.dart';
import '../models/budget_view_model.dart';
import '../models/worm_alert.dart';

/// Tanda cacing: halaman penuh saat sebuah anggaran melewati batasnya. Dune
/// memakai gambar cacing, guncangan, dan pasir; klasik memakai kartu tenang
/// dengan isi dan aksi yang sama.
class WormAlertPage extends StatelessWidget {
  const WormAlertPage({super.key, this.item, this.now = DateTime.now});

  /// Anggaran yang terlampaui. Null: dicari lewat argumen rute `budgetId`.
  final BudgetViewModel? item;

  /// Jam saat ini, supaya sisa hari bisa dites.
  final DateTime Function() now;

  BudgetViewModel? _resolve() {
    if (item != null) return item;
    final id = (Get.arguments as Map?)?['budgetId'];
    if (id == null || !Get.isRegistered<BudgetController>()) return null;
    for (final candidate
        in Get.find<BudgetController>().state.value.data ??
            const <BudgetViewModel>[]) {
      if (candidate.budget.id == id) return candidate;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final resolved = _resolve();
    final alert = resolved == null
        ? null
        : WormAlert.from(resolved, now: now());
    return AppearanceBuilder(
      builder: (context, appearance) {
        if (!appearance.isDune) {
          return _ClassicBody(item: resolved, alert: alert);
        }
        // Halaman peringatan selalu gelap, juga di Dune Siang.
        return DuneScope(
          isDay: false,
          child: Builder(
            builder: (context) => _DuneBody(item: resolved, alert: alert),
          ),
        );
      },
    );
  }
}

String _title(WormAlert alert) => '@name, @month'.trParams({
  'name': alert.name,
  'month': AppLanguage.monthLong(alert.month.month),
});

/// "Rp" dan angkanya tidak dipisah baris: yang turun ke baris kedua "Rp N".
String _over(WormAlert alert) => 'Lewat @amount'.trParams({
  'amount': formatIdr(alert.over).replaceFirst('Rp ', 'Rp\u00A0'),
});

String _detail(WormAlert alert) {
  final used = formatIdr(alert.used);
  final limit = formatIdr(alert.limit);
  final days = alert.daysLeft;
  if (days != null && days > 0) {
    return 'Terpakai @used dari @limit, dan masih ada @days hari sampai akhir periode.'
        .trParams({'used': used, 'limit': limit, 'days': '$days'});
  }
  final head = 'Terpakai @used dari @limit.'.trParams({
    'used': used,
    'limit': limit,
  });
  final tail = days == null
      ? 'Periode ini sudah berakhir.'.tr
      : 'Hari terakhir periode ini.'.tr;
  return '$head $tail';
}

Future<void> _reset(BudgetViewModel item) async {
  final context = Get.context;
  if (context == null) return;
  await showTransactionSheet(
    context,
    editBudget: item.budget,
    initialMode: FinancialInputMode.budget,
  );
  if (Get.isRegistered<BudgetController>()) {
    await Get.find<BudgetController>().load(silent: true);
  }
  Get.back<void>();
}

void _viewTransactions(WormAlert alert) => Get.toNamed(
  AppRoutes.categoryDetail,
  arguments: {'categoryId': alert.categoryId},
);

class _Calm extends StatelessWidget {
  const _Calm();

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Anggaran ini tidak lagi melewati batas.'.tr,
          textAlign: TextAlign.center,
          style: skin.body(context, size: 14, color: skin.ink2),
        ),
      ),
    );
  }
}

class _ClassicBody extends StatelessWidget {
  const _ClassicBody({required this.item, required this.alert});

  final BudgetViewModel? item;
  final WormAlert? alert;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final alert = this.alert;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTitleBar(title: 'Tanda cacing'.tr),
            Expanded(
              child: alert == null
                  ? const _Calm()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      children: [
                        SkinCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    LucideIcons.triangleAlert,
                                    size: 18,
                                    color: skin.alert,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _title(alert),
                                      key: const Key('worm-title'),
                                      style: skin.body(
                                        context,
                                        size: 13,
                                        weight: FontWeight.w700,
                                        color: skin.alert,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _over(alert),
                                key: const Key('worm-over'),
                                style: skin.display(
                                  context,
                                  size: 30,
                                  color: skin.alert,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _detail(alert),
                                key: const Key('worm-detail'),
                                style: skin.body(
                                  context,
                                  size: 13,
                                  color: skin.ink2,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        AppButton(
                          label: 'Atur ulang anggaran'.tr,
                          onPressed: item == null ? null : () => _reset(item!),
                        ),
                        if (alert.categoryId != null) ...[
                          const SizedBox(height: 10),
                          AppButton(
                            label: 'Lihat transaksi @name'.trParams({
                              'name': alert.name,
                            }),
                            kind: AppButtonKind.outline,
                            onPressed: () => _viewTransactions(alert),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DuneBody extends StatefulWidget {
  const _DuneBody({required this.item, required this.alert});

  final BudgetViewModel? item;
  final WormAlert? alert;

  @override
  State<_DuneBody> createState() => _DuneBodyState();
}

class _DuneBodyState extends State<_DuneBody> with TickerProviderStateMixin {
  /// Guncangan 6 px selama 300 ms, lalu pasir jatuh beberapa detik dan diam.
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final AnimationController _sand = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final AnimationController _surge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _surge.value = 1;
      return;
    }
    if (widget.alert != null) AppHaptics.warn();
    _surge.forward();
    _shake.forward();
    _sand.forward();
  }

  @override
  void dispose() {
    _shake.dispose();
    _sand.dispose();
    _surge.dispose();
    super.dispose();
  }

  static const _rust = Color(0xFFFFB08E);
  static const _snow = Color(0xFFFFF1E4);
  static const _ash = Color(0xFFEBC2AC);

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF160805),
      body: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) {
          final t = _shake.value;
          return Transform.translate(
            offset: Offset(math.sin(t * math.pi * 6) * 6 * (1 - t), 0),
            child: child,
          );
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Gambar 660 x 990 di (-142, -60) pada bingkai 390 lebar; ikut
            // lebar layar, bagian bawah tertutup gradasi.
            Positioned(
              left: -142 * size.width / 390,
              top: -60 * size.width / 390,
              width: 660 * size.width / 390,
              height: 990 * size.width / 390,
              child: AnimatedBuilder(
                animation: _surge,
                builder: (context, child) => Transform.scale(
                  scale:
                      1.18 - 0.18 * Curves.easeOutCubic.transform(_surge.value),
                  alignment: const Alignment(0.2, -0.3),
                  child: child,
                ),
                child: const DuneImage(DuneArt.wormRed, isDay: false),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.24, 0.46, 0.68, 0.8],
                  colors: [
                    Color(0x59140603),
                    Color(0x00140603),
                    Color(0x1A140603),
                    Color(0xE6180804),
                    Color(0xFF160805),
                  ],
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _sand,
                builder: (context, _) =>
                    CustomPaint(painter: _SandPainter(progress: _sand.value)),
              ),
            ),
            SafeArea(
              bottom: false,
              minimum: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      math.max(0, 50 - MediaQuery.paddingOf(context).top),
                      16,
                      0,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _CloseButton(onTap: Get.back),
                    ),
                  ),
                  Expanded(
                    child: alert == null
                        ? const _Calm()
                        : LayoutBuilder(
                            builder: (context, box) => SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(
                                24,
                                0,
                                24,
                                math.max(
                                  34,
                                  MediaQuery.paddingOf(context).bottom + 10,
                                ),
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: box.maxHeight - 34,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      _title(alert),
                                      key: const Key('worm-title'),
                                      style: DuneText.body(
                                        context,
                                        size: 15,
                                        weight: FontWeight.w600,
                                        color: _rust,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _over(alert),
                                      key: const Key('worm-over'),
                                      style: DuneText.body(
                                        context,
                                        size: 56,
                                        weight: FontWeight.w700,
                                        color: _snow,
                                        height: 1.04,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    DuneWords(
                                      _detail(alert),
                                      key: const Key('worm-detail'),
                                      delay: const Duration(milliseconds: 500),
                                      style: DuneText.body(
                                        context,
                                        size: 15,
                                        color: _ash,
                                        height: 1.55,
                                      ),
                                    ),
                                    const SizedBox(height: 23),
                                    DuneButton(
                                      label: 'Atur ulang anggaran'.tr,
                                      onPressed: widget.item == null
                                          ? null
                                          : () => _reset(widget.item!),
                                    ),
                                    if (alert.categoryId != null) ...[
                                      const SizedBox(height: 10),
                                      DuneButton(
                                        label: 'Lihat transaksi @name'.trParams(
                                          {'name': alert.name},
                                        ),
                                        kind: DuneButtonKind.ghost,
                                        onPressed: () =>
                                            _viewTransactions(alert),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol tutup bulat 46 px di atas gambar cacing.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Tutup'.tr,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: () {
        AppHaptics.tick();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x991F120B),
              border: Border.all(color: const Color(0x33FFE2BA)),
            ),
            child: const Icon(
              DuneIcons.tutup,
              size: 22,
              color: Color(0xFFF1E6D2),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Dua puluh butir pasir yang jatuh dan hanyut, lalu berhenti.
class _SandPainter extends CustomPainter {
  _SandPainter({required this.progress});

  final double progress;

  static final _grains = () {
    final random = math.Random(77);
    return List.generate(
      20,
      (_) => (
        x: random.nextDouble(),
        y: random.nextDouble() * 0.6,
        speed: 0.4 + random.nextDouble() * 1.2,
        size: 0.8 + random.nextDouble() * 1.4,
        alpha: 0.3 + random.nextDouble() * 0.4,
      ),
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    // Pasir memudar menjelang akhir supaya berhenti tanpa terasa terputus.
    final fade = (1 - progress).clamp(0.0, 1.0);
    final paint = Paint();
    for (final grain in _grains) {
      final x =
          (grain.x * size.width + progress * 120 * grain.speed) % size.width;
      final y =
          (grain.y * size.height + progress * 40 * grain.speed) % size.height;
      paint.color = const Color(
        0xFFFFB98C,
      ).withValues(alpha: grain.alpha * fade);
      canvas.drawRect(Rect.fromLTWH(x, y, grain.size, grain.size), paint);
    }
  }

  @override
  bool shouldRepaint(_SandPainter old) => old.progress != progress;
}
