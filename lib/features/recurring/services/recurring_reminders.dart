import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/constant/domain_enums.dart';
import '../../../core/utils/formatter.dart';
import '../../transaction/models/transaction_model.dart';
import '../../transaction/repositories/transaction_repository.dart';
import '../controllers/recurring_controller.dart';
import '../models/recurring_rule.dart';
import 'recurring_generator.dart';
import '../../../core/utils/date_range.dart';

/// Satu pengingat yang akan dijadwalkan.
class ReminderPlan {
  const ReminderPlan({
    required this.ruleId,
    required this.at,
    required this.title,
    required this.body,
    required this.canRecord,
    this.notificationId,
    this.occurrence = 0,
    this.repeatsDaily = false,
  });

  /// Aturan berulang; null untuk pengingat harian.
  final int? ruleId;
  final DateTime at;
  final String title;
  final String body;

  /// Tombol "Catat" hanya ada untuk pengingat di hari transaksi.
  final bool canRecord;

  /// Id notifikasi bila bukan id aturan (pengingat harian).
  final int? notificationId;

  /// Urutan kemunculan aturan yang dijadwalkan (0 = yang paling dekat).
  final int occurrence;

  /// Bila true, notifikasi diulang tiap 24 jam sejak [at] tanpa menunggu
  /// app dibuka lagi.
  final bool repeatsDaily;

  bool get isDaily => ruleId == null;

  /// Id notifikasi; tiap kemunculan aturan punya id sendiri supaya
  /// beberapa jadwal ke depan bisa menunggu bersamaan.
  int get id => notificationId ?? ruleId! + occurrence * occurrenceStride;

  /// Jarak id antar kemunculan; harus di bawah [DailyReminderPlanner.idBase].
  static const occurrenceStride = 100000;

  /// Isi payload notifikasi: `rule:<id>` atau `daily`.
  String get payload => isDaily ? ReminderPayload.daily : 'rule:$ruleId';
}

/// Format payload notifikasi dan cara membacanya.
abstract final class ReminderPayload {
  static const daily = 'daily';

  /// Id aturan dari payload; payload lama berupa angka saja.
  static int? ruleId(String? payload) {
    if (payload == null) return null;
    return int.tryParse(
      payload.startsWith('rule:') ? payload.substring(5) : payload,
    );
  }
}

/// Pengaturan pengingat harian.
class DailyReminderConfig {
  const DailyReminderConfig({required this.enabled, this.minutes = 21 * 60});

  static const off = DailyReminderConfig(enabled: false);

  final bool enabled;

  /// Menit sejak tengah malam (21 * 60 = 21.00).
  final int minutes;
}

/// Pengingat "Sudah catat pengeluaran hari ini?" tiap hari pada jam pilihan.
///
/// Hanya satu notifikasi yang berulang tiap 24 jam, jadi tetap berbunyi
/// walau app tidak dibuka berhari-hari. Awalnya hari ini bila belum lewat
/// jamnya dan belum ada transaksi; selain itu mulai besok. Tanpa I/O.
class DailyReminderPlanner {
  const DailyReminderPlanner();

  static const id = 900000;

  List<ReminderPlan> plan(
    DailyReminderConfig config,
    DateTime now, {
    required bool hasTransactionToday,
  }) {
    if (!config.enabled) return const [];
    final hour = config.minutes ~/ 60;
    final minute = config.minutes % 60;
    var first = DateTime(now.year, now.month, now.day, hour, minute);
    if (hasTransactionToday || !first.isAfter(now)) {
      first = DateTime(now.year, now.month, now.day + 1, hour, minute);
    }
    return [
      ReminderPlan(
        ruleId: null,
        notificationId: id,
        at: first,
        canRecord: false,
        repeatsDaily: true,
        title: 'Sudah catat pengeluaran hari ini?'.tr,
        body: 'Ketuk untuk langsung mencatat. Cuma 10 detik.'.tr,
      ),
    ];
  }
}

/// Ketukan badan notifikasi yang menunggu diproses: buka Catat Keuangan.
class ReminderOpen {
  const ReminderOpen(this.ruleId);

  /// Aturan untuk mengisi form; null = pengingat harian (form kosong).
  final int? ruleId;
}

/// Menghitung pengingat berikutnya untuk tiap aturan. Tanpa I/O.
class RecurringReminderPlanner {
  const RecurringReminderPlanner({
    this.generator = const RecurringGenerator(),
    this.hour = 8,
    this.horizon = 3,
  });

  final RecurringGenerator generator;

  /// Jam pengingat (waktu lokal).
  final int hour;

  /// Berapa kemunculan ke depan yang dijadwalkan sekaligus, supaya
  /// pengingat berikutnya tetap ada walau app tidak dibuka.
  final int horizon;

  /// [minutes] (menit sejak tengah malam) mengganti [hour] bila diberikan.
  List<ReminderPlan> plan(
    List<RecurringRule> rules,
    DateTime now, {
    int? minutes,
  }) {
    final plans = <ReminderPlan>[];
    final atHour = minutes == null ? hour : minutes ~/ 60;
    final atMinute = minutes == null ? 0 : minutes % 60;
    for (final rule in rules) {
      final id = rule.id;
      final before = rule.remindDaysBefore;
      if (id == null || before == null || !rule.isActive) continue;
      var from = DateTime(now.year, now.month, now.day);
      var found = 0;
      // Percobaan ekstra untuk kemunculan yang pengingatnya sudah lewat.
      for (
        var attempt = 0;
        attempt < horizon + 2 && found < horizon;
        attempt++
      ) {
        final due = generator.nextOn(rule, from);
        if (due == null) break;
        final day = due.subtract(Duration(days: before));
        final at = DateTime(day.year, day.month, day.day, atHour, atMinute);
        if (at.isAfter(now)) {
          plans.add(_planFor(rule, id, at, before, found));
          found++;
        }
        from = due.add(const Duration(days: 1));
      }
    }
    return plans;
  }

  ReminderPlan _planFor(
    RecurringRule rule,
    int id,
    DateTime at,
    int before,
    int occurrence,
  ) {
    final amount = formatIdr(rule.amount);
    final sameDay = before == 0;
    return ReminderPlan(
      ruleId: id,
      at: at,
      occurrence: occurrence,
      canRecord: sameDay,
      title: sameDay
          ? '@name hari ini · @amount'.trParams({
              'name': rule.name,
              'amount': amount,
            })
          : 'Besok: @name · @amount'.trParams({
              'name': rule.name,
              'amount': amount,
            }),
      body: sameDay
          ? 'Transaksi berulang. Ketuk Catat untuk mencatatnya.'.tr
          : 'Transaksi berulang besok. Siapkan saldonya.'.tr,
    );
  }
}

/// Lapisan notifikasi, dipisah supaya layanan bisa dites tanpa plugin.
abstract interface class ReminderNotifier {
  Future<void> cancelAll();
  Future<void> schedule(ReminderPlan plan);
  Future<bool> requestPermission();
}

/// Notifikasi lokal lewat flutter_local_notifications. Jadwal memakai waktu
/// absolut (UTC) dan mode tidak eksak, jadi tidak butuh izin alarm eksak dan
/// tidak berjalan terus di latar.
class LocalReminderNotifier implements ReminderNotifier {
  LocalReminderNotifier([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const recordAction = 'catat';
  static const skipAction = 'lewati';
  static const _channelId = 'recurring_reminders';
  static const _dailyChannelId = 'daily_reminder';

  /// Ikon kecil monokrom logo Tally (res/drawable/ic_stat_tally.xml).
  static const smallIcon = 'ic_stat_tally';
  static const _ink = Color(0xFF1C1B19);

  FlutterLocalNotificationsPlugin get plugin => _plugin;

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<bool> requestPermission() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission() ??
      false;

  @override
  Future<void> schedule(ReminderPlan plan) => _plugin.zonedSchedule(
    id: plan.id,
    scheduledDate: tz.TZDateTime.from(plan.at, tz.UTC),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    // Jadwal harian diulang di jam yang sama tiap 24 jam (waktu UTC mutlak).
    matchDateTimeComponents: plan.repeatsDaily ? DateTimeComponents.time : null,
    title: plan.title,
    body: plan.body,
    payload: plan.payload,
    notificationDetails: NotificationDetails(
      android: plan.isDaily
          ? AndroidNotificationDetails(
              _dailyChannelId,
              'Pengingat harian'.tr,
              channelDescription:
                  'Mengingatkan mencatat bila hari ini belum ada transaksi.'.tr,
              icon: smallIcon,
              color: _ink,
            )
          : _recurringDetails(plan),
    ),
  );

  AndroidNotificationDetails _recurringDetails(ReminderPlan plan) =>
      AndroidNotificationDetails(
        _channelId,
        'Pengingat transaksi berulang'.tr,
        channelDescription: 'Mengingatkan transaksi berulang di tanggalnya.'.tr,
        icon: smallIcon,
        color: _ink,
        actions: [
          if (plan.canRecord)
            AndroidNotificationAction(
              recordAction,
              'Catat'.tr,
              showsUserInterface: true,
              cancelNotification: true,
            ),
          AndroidNotificationAction(
            skipAction,
            'Lewati'.tr,
            cancelNotification: true,
          ),
        ],
      );
}

/// Menjadwalkan ulang pengingat dan menangani ketukan notifikasi.
///
/// "Catat" membuka app; setelah kunci dibuka, transaksi untuk aturan itu
/// dicatat (lihat [consumePendingRecord]). "Lewati" hanya menutup notifikasi.
/// Mengetuk badan notifikasi membuka Catat Keuangan (lihat [takePendingOpen]).
class RecurringReminderService {
  RecurringReminderService({
    required RecurringStore store,
    required TransactionRepository transactions,
    ReminderNotifier? notifier,
    this.planner = const RecurringReminderPlanner(),
    this.dailyPlanner = const DailyReminderPlanner(),
    this.generator = const RecurringGenerator(),
    Future<DailyReminderConfig> Function()? dailyConfig,
    Future<int> Function()? reminderMinutes,
    DateTime Function()? clock,
  }) : _store = store,
       _transactions = transactions,
       _notifier = notifier ?? LocalReminderNotifier(),
       _dailyConfig = dailyConfig,
       _reminderMinutes = reminderMinutes,
       _clock = clock ?? DateTime.now;

  final RecurringStore _store;
  final TransactionRepository _transactions;
  final ReminderNotifier _notifier;
  final RecurringReminderPlanner planner;
  final DailyReminderPlanner dailyPlanner;
  final RecurringGenerator generator;
  final Future<DailyReminderConfig> Function()? _dailyConfig;

  /// Jam pengingat aturan berulang (menit); null memakai jam bawaan planner.
  final Future<int> Function()? _reminderMinutes;
  final DateTime Function() _clock;

  /// Aturan yang tombol "Catat"-nya ditekan dan belum diproses.
  int? pendingRecordRuleId;

  /// Dipanggil saat "Catat" ditekan ketika app sedang berjalan.
  VoidCallback? onRecordRequested;

  /// Badan notifikasi yang diketuk dan belum diproses.
  ReminderOpen? pendingOpen;

  /// Dipanggil saat badan notifikasi diketuk ketika app sedang berjalan.
  VoidCallback? onOpenRequested;

  /// Penangan notifikasi lain yang memakai plugin yang sama (mis. draf).
  /// Mengembalikan true bila respons sudah ditangani.
  final responseHandlers = <bool Function(NotificationResponse)>[];

  /// Menyiapkan plugin dan membaca notifikasi yang membuka app.
  Future<void> init() async {
    final notifier = _notifier;
    if (notifier is! LocalReminderNotifier) return;
    try {
      await notifier.plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(
            LocalReminderNotifier.smallIcon,
          ),
        ),
        onDidReceiveNotificationResponse: handleResponse,
      );
      final launch = await notifier.plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && response != null) {
        handleResponse(response);
      }
    } catch (error) {
      debugPrint('Pengingat tidak bisa disiapkan: $error');
    }
  }

  void handleResponse(NotificationResponse response) {
    for (final handler in responseHandlers) {
      if (handler(response)) return;
    }
    final action = response.actionId;
    if (action == LocalReminderNotifier.recordAction) {
      pendingRecordRuleId = ReminderPayload.ruleId(response.payload);
      onRecordRequested?.call();
      return;
    }
    if (action != null && action.isNotEmpty) return;
    final payload = response.payload;
    if (payload == ReminderPayload.daily) {
      pendingOpen = const ReminderOpen(null);
    } else {
      final ruleId = ReminderPayload.ruleId(payload);
      if (ruleId == null) return;
      pendingOpen = ReminderOpen(ruleId);
    }
    onOpenRequested?.call();
  }

  /// Mengambil ketukan badan notifikasi yang tertunda (sekali pakai).
  ReminderOpen? takePendingOpen() {
    final open = pendingOpen;
    pendingOpen = null;
    return open;
  }

  Future<RecurringRule?> ruleById(int id) async =>
      (await _store.getAll()).where((r) => r.id == id).firstOrNull;

  Future<bool> requestPermission() => _notifier.requestPermission();

  /// Membatalkan semua pengingat lalu menjadwalkan yang berikutnya.
  Future<void> reschedule() {
    // Panggilan beruntun (buka app, ubah data, ganti pengaturan) dijalankan
    // satu per satu supaya cancelAll tidak menghapus jadwal yang baru dibuat.
    final run = _lastReschedule.then((_) => _reschedule());
    _lastReschedule = run;
    return run;
  }

  Future<void> _lastReschedule = Future.value();

  Future<void> _reschedule() async {
    try {
      final now = _clock();
      final plans = [
        ...planner.plan(
          await _store.getAll(),
          now,
          minutes: await _reminderMinutes?.call(),
        ),
        ...await _dailyPlans(now),
      ];
      await _notifier.cancelAll();
      for (final plan in plans) {
        await _notifier.schedule(plan);
      }
    } catch (error) {
      debugPrint('Pengingat gagal dijadwalkan: $error');
    }
  }

  Future<List<ReminderPlan>> _dailyPlans(DateTime now) async {
    final load = _dailyConfig;
    if (load == null) return const [];
    final config = await load();
    if (!config.enabled) return const [];
    final today = DateTime(now.year, now.month, now.day);
    final count = await _transactions.count(
      range: DateRange(start: today, end: today),
    );
    return dailyPlanner.plan(config, now, hasTransactionToday: count > 0);
  }

  /// Mencatat transaksi untuk aturan yang tombol "Catat"-nya ditekan.
  /// Mengembalikan nama aturan bila ada yang tercatat.
  Future<String?> consumePendingRecord() async {
    final ruleId = pendingRecordRuleId;
    pendingRecordRuleId = null;
    if (ruleId == null) return null;
    final rule = (await _store.getAll())
        .where((r) => r.id == ruleId)
        .firstOrNull;
    if (rule == null) return null;
    final dues = generator.dueOn(rule, _clock());
    if (dues.isEmpty) return null;
    final now = DateTime.now();
    for (final due in dues) {
      await _transactions.insert(
        TransactionModel(
          type: rule.type == RecurringType.income
              ? TransactionType.income
              : TransactionType.expense,
          title: rule.name,
          amount: rule.amount,
          transactionDate: due,
          categoryId: rule.categoryId,
          merchantOrSource: rule.name,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _store.markGenerated(ruleId, due);
    }
    return rule.name;
  }
}
