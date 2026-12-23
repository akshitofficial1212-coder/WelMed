import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../main.dart' show navigatorKey;
import '../models/models.dart';
import '../screens/alarm_screen.dart';
import 'storage_service.dart';
import 'windows_scheduler_service.dart';
import 'web_notification_service_stub.dart'
    if (dart.library.js_interop) 'web_notification_service.dart';

/// The 10 types in WelMed's Notification Taxonomy
enum WelMedNotificationType {
  doseReminderUpcoming,     // 1A: 5 min before scheduled dose
  doseReminderDue,          // 1B: At scheduled dose time
  lateDoseEscalation,       // 2:  5 min after (and up to 1-3h) unlogged escalation
  feelingCheckIn,           // 3:  In-app prompt upon saving taken dose
  dailySummary,             // 4:  Scheduled at wind-down time (e.g., 9 PM)
  weeklySummary,            // 5:  Scheduled Sunday evening (e.g., 6 PM)
  streakMilestone,          // 6:  Moment threshold (7, 14, 30, 60, 90) crossed
  courseRefillAlert,        // 7:  2 days remaining in course or refill notice
  googleReviewPrompt,       // 8:  Streak-gated (30+ days), rare & polite
  reengagementInactivity,   // 9:  3 consecutive days of inactivity
}

/// Test-notification metadata for [NotificationService.testNotification].
typedef _TestNotif = ({String title, String body, String payload, bool isDoseAlert});

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  Timer? _periodicCheckTimer;

  /// Guard against overlapping [evaluateAllTriggers] invocations (see timer callback).
  bool _evaluating = false;

  /// Tracks notification IDs triggered during the current calendar date to eliminate duplication.
  final Set<String> _firedNotificationKeysToday = {};
  String _lastTrackedDay = '';

  bool get isInitialized => _isInitialized;
  bool get isSystemActive => _isInitialized && _periodicCheckTimer != null && _periodicCheckTimer!.isActive;

  /// Callback when user taps a notification payload (e.g. 'checklist', 'overall')
  void Function(String targetRoute)? onNotificationTap;

  /// In-app banner callback for feeling check or immediate milestone
  void Function(String title, String message, WelMedNotificationType type)? onInAppNotification;

  // ==========================================
  // HELPERS — Time parsing, ID generation, dose iteration
  // ==========================================

  /// Parse "HH:MM" into a DateTime for today (or the given [date]).
  DateTime _todayAt(String timeStr, {DateTime? date}) {
    final parts = timeStr.split(':');
    final d = date ?? DateTime.now();
    return DateTime(
      d.year,
      d.month,
      d.day,
      int.tryParse(parts[0]) ?? 0,
      parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
  }

  /// Generate a stable, bounded notification ID from a descriptive [seed].
  int _notifId(String seed) => seed.hashCode.abs() % 100000;

  /// Yields (medicine, timeStr, scheduledTime) for all unlogged doses today.
  Iterable<(Medicine, String, DateTime)> _unloggedDosesToday(
      StorageService storage, DateTime now) sync* {
    for (final med in storage.activeMedicines) {
      for (final timeStr in med.scheduleTimes) {
        final scheduledTime = _todayAt(timeStr, date: now);
        if (storage.isDoseLoggedToday(med.id, timeStr)) continue;
        yield (med, timeStr, scheduledTime);
      }
    }
  }

  // ==========================================
  // INIT / DISPOSE
  // ==========================================

  Future<void> init({void Function(String targetRoute)? onTap}) async {
    if (_isInitialized) return;
    onNotificationTap = onTap;

    // Initialize local timezone data for exact alarm scheduling
    try {
      tz_data.initializeTimeZones();
      if (!kIsWeb) {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      }
    } catch (e) {
      debugPrint('[WelMed] Timezone initialization fallback: $e');
    }

    // ── Web (Chrome / Safari / Firefox): Web Notification API + Service Worker ─
    if (kIsWeb) {
      WebNotificationService.setTapCallback((payload) {
        onNotificationTap?.call(payload);
      });
      await WebNotificationService.requestPermission();
    }
    // ── Windows: native WinRT Toast via Task Scheduler ───────────────────────
    else if (Platform.isWindows) {
      await WindowsSchedulerService.initialize();
    }
    // ── Android / iOS / macOS / Linux: flutter_local_notifications ───────────
    else {
      const androidSettings =
          AndroidInitializationSettings('ic_stat_welmed');

      final takeAction = DarwinNotificationAction.plain(
        'TAKE',
        'Take Now',
        options: {DarwinNotificationActionOption.foreground},
      );
      final snoozeAction = DarwinNotificationAction.plain(
        'SNOOZE_5',
        'Snooze 5m',
        options: {},
      );
      final skipAction = DarwinNotificationAction.plain(
        'SKIP',
        'Skip',
        options: {DarwinNotificationActionOption.destructive},
      );
      final alarmCategory = DarwinNotificationCategory(
        'DOSE_ALARM',
        actions: [takeAction, snoozeAction, skipAction],
        options: {DarwinNotificationCategoryOption.hiddenPreviewShowTitle},
      );

      final darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        notificationCategories: [alarmCategory],
      );

      LinuxInitializationSettings? linuxSettings;
      if (Platform.isLinux) {
        linuxSettings = const LinuxInitializationSettings(
          defaultActionName: 'Open WelMed',
        );
      }

      final initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
        linux: linuxSettings,
      );

      try {
        await _notificationsPlugin.initialize(
          initSettings,
          onDidReceiveNotificationResponse: (details) {
            final payload = details.payload ?? 'checklist';
            onNotificationTap?.call(payload);
            _handleIosAction(details.actionId, details.payload);
          },
        );
        if (Platform.isIOS || Platform.isMacOS) {
          await _registerIosCategories();
        }

        if (Platform.isAndroid) {
          final androidPlugin = _notificationsPlugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>();
          if (androidPlugin != null) {
            await androidPlugin.createNotificationChannel(
              const AndroidNotificationChannel(
                'welmed_alarm_channel',
                'Medication Alarms',
                description:
                    'Full-screen alarm that wakes the device for scheduled medications',
                importance: Importance.max,
                playSound: true,
                enableVibration: true,
              ),
            );
            await androidPlugin.createNotificationChannel(
              const AndroidNotificationChannel(
                'welmed_general_channel',
                'WelMed Health Summaries',
                description:
                    'Daily and weekly adherence insights and milestone celebrations',
                importance: Importance.defaultImportance,
                playSound: true,
              ),
            );
            try {
              await androidPlugin.requestNotificationsPermission();
            } catch (e) {
              debugPrint('WelMed Android notification permission request: $e');
            }
            try {
              await androidPlugin.requestExactAlarmsPermission();
            } catch (e) {
              debugPrint('WelMed Android exact alarm permission request: $e');
            }
          }
        }
      } catch (e) {
        debugPrint('WelMed Notification init fallback: $e');
      }
    }

    _isInitialized = true;

    // Reschedule OS-level exact alarms on Android / iOS
    rescheduleAllExactAlarms();

    // Periodic in-app evaluator (every 60 s while app is open).
    _periodicCheckTimer?.cancel();
    _periodicCheckTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_evaluating) return;
      evaluateAllTriggers();
    });

    evaluateAllTriggers();
  }

  void dispose() {
    _periodicCheckTimer?.cancel();
  }

  /// Re-fires a dose alarm after [snoozeMinutes] — called by the Snooze button
  /// on the alarm screen. Uses Future.delayed so it fires without a scheduler.
  void fireSnoozeNotification(
      Medicine medicine, String timeStr, int snoozeMinutes) {
    Future.delayed(Duration(minutes: snoozeMinutes), () {
      _showNotification(
        id: _notifId('snooze_${medicine.id}_${timeStr}_$snoozeMinutes'),
        title: 'Snoozed: ${medicine.name} (${medicine.fullDose})',
        body: 'Your snoozed reminder — time to take your $timeStr dose.',
        payload: 'alarm|${medicine.id}|$timeStr',
        notificationType: WelMedNotificationType.doseReminderDue,
        bypassQuietHours: true,
        isDoseAlert: true,
      );
    });
  }

  // ==========================================
  // GOVERNANCE RULES
  // ==========================================

  /// Quiet hours check: Default 10 PM - 7 AM
  /// Dose reminders bypass quiet hours if medically scheduled. All other 8 types are suppressed.
  bool isInQuietHours(StorageService storage, {DateTime? time}) {
    final now = time ?? DateTime.now();
    final startParts = storage.quietHoursStart.split(':');
    final endParts = storage.quietHoursEnd.split(':');

    final startHour = int.tryParse(startParts[0]) ?? 22;
    final startMin = startParts.length > 1 ? (int.tryParse(startParts[1]) ?? 0) : 0;
    final endHour = int.tryParse(endParts[0]) ?? 7;
    final endMin = endParts.length > 1 ? (int.tryParse(endParts[1]) ?? 0) : 0;

    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = startHour * 60 + startMin;
    final endMinutes = endHour * 60 + endMin;

    if (startMinutes > endMinutes) {
      // Overnight (e.g., 22:00 -> 07:00)
      return currentMinutes >= startMinutes || currentMinutes < endMinutes;
    } else {
      return currentMinutes >= startMinutes && currentMinutes < endMinutes;
    }
  }

  /// Check if non-dose notification can fire under daily cap (max 2/day)
  bool canFireNonDose(StorageService storage) {
    if (!storage.notificationsEnabled) return false;
    if (isInQuietHours(storage)) return false;
    return storage.canFireNonDoseNotification();
  }

  // ==========================================
  // DISPATCH CORE
  // ==========================================

  Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
    required WelMedNotificationType notificationType,
    bool bypassQuietHours = false,
    bool isDoseAlert = false,
    StorageService? storageOverride,
  }) async {
    final storage = storageOverride ?? StorageService();
    if (!storage.notificationsEnabled) return;

    if (!bypassQuietHours && isInQuietHours(storage)) {
      debugPrint('WelMed Notification suppressed by Quiet Hours: $title');
      return;
    }

    // Milestones and dose alerts are exempt from the 2/day daily cap
    final isCapExempt = isDoseAlert ||
        notificationType == WelMedNotificationType.streakMilestone;
    if (!isCapExempt) {
      if (!storage.canFireNonDoseNotification()) {
        debugPrint('WelMed Notification suppressed by Daily Cap (2/day): $title');
        return;
      }
      await storage.incrementDailyNonDoseNotification();
    }

    // ── Web (Chrome): Web Notification API + Service Worker ──────────────────
    if (kIsWeb) {
      // Fire native browser Toast (OS-level on Windows, macOS, Linux)
      await WebNotificationService.showNotification(
        title: title,
        body: body,
        payload: payload,
        isAlarm: isDoseAlert,
      );
      // Also fire in-app banner with exact notification type
      onInAppNotification?.call(title, body, notificationType);
      return;
    }

    // ── Windows: route through WinRT Toast + Task Scheduler queue ────────────
    if (Platform.isWindows) {
      await WindowsSchedulerService.queueNotification(
        id: id,
        title: title,
        body: body,
        payload: payload,
        isAlarm: isDoseAlert,
      );
      onInAppNotification?.call(title, body, notificationType);
      return;
    }

    // ── Android / iOS / macOS / Linux: flutter_local_notifications ───────────
    final androidDetails = AndroidNotificationDetails(
      isDoseAlert ? 'welmed_alarm_channel' : 'welmed_general_channel',
      isDoseAlert ? 'Medication Alarms' : 'WelMed Health Summaries',
      channelDescription: isDoseAlert
          ? 'Full-screen alarm that wakes the device for scheduled medications'
          : 'Daily and weekly adherence insights and milestone celebrations',
      importance: isDoseAlert ? Importance.max : Importance.defaultImportance,
      priority: isDoseAlert ? Priority.max : Priority.defaultPriority,
      showWhen: true,
      icon: 'ic_stat_welmed',
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      channelShowBadge: true,
      playSound: true,
      enableVibration: true,
      // fullScreenIntent = true → Android fires the alarm screen over lock screen
      fullScreenIntent: isDoseAlert,
      // PUBLIC = notification content visible on lock screen without unlocking
      visibility: isDoseAlert
          ? NotificationVisibility.public
          : NotificationVisibility.private,
      // Keep alarm style
      category: isDoseAlert ? AndroidNotificationCategory.alarm : null,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      // timeSensitive = interrupts Focus / Do Not Disturb on iOS 15+
      interruptionLevel: isDoseAlert
          ? InterruptionLevel.timeSensitive
          : InterruptionLevel.active,
      // iOS notification action buttons (Take / Snooze / Skip from lock screen)
      categoryIdentifier: isDoseAlert ? 'DOSE_ALARM' : null,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
    try {
      await _notificationsPlugin.show(id, title, body, details, payload: payload);
    } catch (e) {
      debugPrint('Local notification show: $e');
    }

    // Also trigger in-app notification callback with exact notification type
    onInAppNotification?.call(title, body, notificationType);
  }

  /// Request permissions on iOS/macOS.
  /// Note: Categories are declared in DarwinInitializationSettings above.
  Future<void> _registerIosCategories() async {
    if (kIsWeb) return;
    try {
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
            critical: false,
          );
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('WelMed iOS permission request: $e');
    }
  }

  /// Handle iOS lock-screen action button taps (Take Now / Snooze 5m / Skip).
  void _handleIosAction(String? actionId, String? payload) {
    if (actionId == null || payload == null) return;
    final parts = payload.split('|');
    if (parts.isEmpty || parts[0] != 'alarm') return;
    final medId = parts.length > 1 ? parts[1] : null;
    final timeStr = parts.length > 2 ? parts[2] : null;
    if (medId == null || timeStr == null) return;

    final storage = StorageService();
    Medicine? med;
    try { med = storage.medicines.firstWhere((m) => m.id == medId); } catch (_) { return; }

    final now = DateTime.now();
    final scheduledTime = _todayAt(timeStr, date: now);

    switch (actionId) {
      case 'TAKE':
        storage.logDose(medicineId: medId, scheduledTime: scheduledTime,
            recordedTime: now, status: DoseStatus.taken,
            notes: 'Confirmed from iOS lock screen');
        break;
      case 'SNOOZE_5':
        fireSnoozeNotification(med, timeStr, 5);
        break;
      case 'SKIP':
        storage.logDose(medicineId: medId, scheduledTime: scheduledTime,
            recordedTime: now, status: DoseStatus.skipped,
            notes: 'Skipped from iOS lock screen');
        break;
    }
  }

  // ==========================================
  // EXACT OS ALARM SCHEDULING (ANDROID / IOS / MACOS)
  // ==========================================

  /// Ahead-of-time exact OS alarm scheduling via flutter_local_notifications.
  /// Schedules exact daily repeating alarms for all active medicines so alarms
  /// fire reliably even when the phone is locked or the app is killed.
  Future<void> rescheduleAllExactAlarms() async {
    if (kIsWeb || Platform.isWindows) return;

    try {
      final storage = StorageService();
      if (!storage.hasCompletedOnboarding || !storage.notificationsEnabled) {
        await _notificationsPlugin.cancelAll();
        return;
      }

      // Cancel existing scheduled dose alarms to prevent stale triggers
      for (final med in storage.medicines) {
        for (final timeStr in med.scheduleTimes) {
          final id = _notifId('exact_${med.id}_$timeStr');
          await _notificationsPlugin.cancel(id);
        }
      }

      final activeMeds = storage.activeMedicines;
      final now = DateTime.now();

      for (final med in activeMeds) {
        for (final timeStr in med.scheduleTimes) {
          final parts = timeStr.split(':');
          if (parts.isEmpty) continue;
          final hour = int.tryParse(parts[0]) ?? 0;
          final min = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

          // Schedule for next occurrence
          var scheduledDate = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day,
            hour,
            min,
          );
          if (scheduledDate.isBefore(now)) {
            scheduledDate = scheduledDate.add(const Duration(days: 1));
          }

          final id = _notifId('exact_${med.id}_$timeStr');
          final title = 'Time for ${med.name} (${med.fullDose})';
          final body = med.specialInstructions.isNotEmpty
              ? 'Instructions: ${med.specialInstructions}'
              : 'Keep your therapeutic levels on track.';
          final payload = 'alarm|${med.id}|$timeStr';

          const androidDetails = AndroidNotificationDetails(
            'welmed_alarm_channel',
            'Medication Alarms',
            channelDescription:
                'Full-screen alarm that wakes the device for scheduled medications',
            importance: Importance.max,
            priority: Priority.max,
            showWhen: true,
            icon: 'ic_stat_welmed',
            largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
            channelShowBadge: true,
            playSound: true,
            enableVibration: true,
            fullScreenIntent: true,
            visibility: NotificationVisibility.public,
            category: AndroidNotificationCategory.alarm,
          );

          const darwinDetails = DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
            categoryIdentifier: 'DOSE_ALARM',
          );

          const details = NotificationDetails(
            android: androidDetails,
            iOS: darwinDetails,
            macOS: darwinDetails,
          );

          await _notificationsPlugin.zonedSchedule(
            id,
            title,
            body,
            scheduledDate,
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: payload,
          );
        }
      }
      debugPrint('[WelMed] Rescheduled all exact alarms successfully.');
    } catch (e) {
      debugPrint('[WelMed] rescheduleAllExactAlarms error: $e');
    }
  }

  // ==========================================
  // TYPE 1: DOSE REMINDERS (5 MIN BEFORE & AT SCHEDULED TIME)
  // ==========================================

  /// Check all active medicines for today and fire upcoming / due dose reminders
  void checkDoseReminders(StorageService storage, DateTime now) {
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    if (_lastTrackedDay != todayStr) {
      _firedNotificationKeysToday.clear();
      _lastTrackedDay = todayStr;
    }

    for (final (med, timeStr, scheduledTime) in _unloggedDosesToday(storage, now)) {
      // 1A. 5 MINUTES BEFORE (Upcoming notification)
      final diffFromScheduled = scheduledTime.difference(now);
      final upcomingKey = 'upcoming_${med.id}_$timeStr';
      if (diffFromScheduled.inMinutes >= 3 &&
          diffFromScheduled.inMinutes <= 6 &&
          !_firedNotificationKeysToday.contains(upcomingKey)) {
        _firedNotificationKeysToday.add(upcomingKey);
        _showNotification(
          id: _notifId(upcomingKey),
          title: 'Upcoming: ${med.name} (${med.fullDose})',
          body:
              'Scheduled in 5 minutes at $timeStr. ${med.specialInstructions.isNotEmpty ? "Note: ${med.specialInstructions}" : ""}',
          payload: 'alarm|${med.id}|$timeStr',
          notificationType: WelMedNotificationType.doseReminderUpcoming,
          bypassQuietHours: true,
          isDoseAlert: true,
          storageOverride: storage,
        );
      }

      // 1B. AT SCHEDULED TIME (Due notification — triggers full-screen alarm)
      // Generous window [-120s, +90s] with key deduplication to guarantee firing
      // even with clock drift, timer jitter, or delayed execution.
      final dueKey = 'due_${med.id}_$timeStr';
      if (diffFromScheduled.inSeconds >= -120 &&
          diffFromScheduled.inSeconds <= 90 &&
          !_firedNotificationKeysToday.contains(dueKey)) {
        _firedNotificationKeysToday.add(dueKey);
        _showNotification(
          id: _notifId(dueKey),
          title: 'Time for ${med.name} (${med.fullDose})',
          body: med.specialInstructions.isNotEmpty
              ? 'Instructions: ${med.specialInstructions}'
              : 'Keep your therapeutic levels on track.',
          payload: 'alarm|${med.id}|$timeStr',
          notificationType: WelMedNotificationType.doseReminderDue,
          bypassQuietHours: true,
          isDoseAlert: true,
          storageOverride: storage,
        );

        // Auto-launch AlarmScreen directly if app is in the foreground
        _autoLaunchAlarmScreenIfForeground(med.id, scheduledTime);
      }
    }
  }

  /// Automatically launches the AlarmScreen when the app is currently running in the foreground
  void _autoLaunchAlarmScreenIfForeground(String medId, DateTime scheduledTime) {
    try {
      final nav = navigatorKey.currentState;
      if (nav != null) {
        nav.push(MaterialPageRoute(
          builder: (_) => AlarmScreen(
            focusMedicineId: medId,
            focusScheduledTime: scheduledTime,
          ),
        ));
      }
    } catch (e) {
      debugPrint('[WelMed] Auto-launch alarm screen failed: $e');
    }
  }

  // ==========================================
  // TYPE 2: LATE DOSE ESCALATION (5 MIN LATER IF UNLOGGED, & 1-2H CALIBRATED)
  // ==========================================

  void checkLateDoseEscalation(StorageService storage, DateTime now) {
    for (final (med, timeStr, scheduledTime) in _unloggedDosesToday(storage, now)) {
      // If in the future, ignore
      if (now.isBefore(scheduledTime)) continue;

      final elapsed = now.difference(scheduledTime);

      // 2A: 5 MINUTES LATER (First prompt if unlogged)
      // Window widened to 7 min to survive 60s timer jitter (was <=6).
      if (elapsed.inMinutes >= 5 && elapsed.inMinutes <= 7) {
        _showNotification(
          id: _notifId('late5_${med.id}_$timeStr'),
          title: 'Late Dose Reminder: ${med.name}',
          body: 'Your $timeStr dose of ${med.name} has not been recorded yet. Tap to log when ready.',
          payload: 'checklist',
          notificationType: WelMedNotificationType.lateDoseEscalation,
          bypassQuietHours: true,
          isDoseAlert: true,
          storageOverride: storage,
        );
      }

      // 2B: 2 HOURS LATER (Calm escalation, calibrated to avoid anxiety)
      // Window widened to 4 min to survive 60s timer jitter (was <=2).
      if (elapsed.inHours == 2 && elapsed.inMinutes % 60 <= 4) {
        _showNotification(
          id: _notifId('late2h_${med.id}_$timeStr'),
          title: 'Waiting for you: ${med.name}',
          body: 'Your scheduled $timeStr ${med.name} is still waiting. No rush — log it whenever you\'re ready.',
          payload: 'checklist',
          notificationType: WelMedNotificationType.lateDoseEscalation,
          bypassQuietHours: true,
          isDoseAlert: true,
          storageOverride: storage,
        );
      }
    }
  }

  // ==========================================
  // TYPE 4: DAILY SUMMARY NOTIFICATION (END OF DAY / WIND-DOWN)
  // ==========================================

  Future<void> checkDailySummary(StorageService storage, DateTime now) async {
    final windDownParts = storage.windDownTime.split(':');
    final targetHour = int.tryParse(windDownParts[0]) ?? 21;
    final targetMin = windDownParts.length > 1 ? (int.tryParse(windDownParts[1]) ?? 0) : 0;

    // Guard: fire at most once per calendar day — prevents duplicate firings
    // if the 60s timer evaluates multiple times during the 2-minute window.
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    if (storage.lastDailySummaryDate == todayStr) return;

    // Check if current time matches wind-down window (within 2 minutes)
    if (now.hour != targetHour || (now.minute - targetMin).abs() > 2) {
      return;
    }

    // Count today's scheduled vs taken
    int todayScheduled = 0;
    int todayLogged = 0;
    int todaySkipped = 0;

    for (final med in storage.activeMedicines) {
      todayScheduled += med.scheduleTimes.length;
      for (final timeStr in med.scheduleTimes) {
        final scheduled = _todayAt(timeStr, date: now);
        final records = storage.doseRecords.where((r) {
          return r.medicineId == med.id &&
              r.scheduledTime.year == now.year &&
              r.scheduledTime.month == now.month &&
              r.scheduledTime.day == now.day &&
              r.scheduledTime.hour == scheduled.hour &&
              r.scheduledTime.minute == scheduled.minute;
        });

        if (records.any((r) => r.status == DoseStatus.taken || r.status == DoseStatus.late)) {
          todayLogged++;
        } else if (records.any((r) => r.status == DoseStatus.skipped)) {
          todaySkipped++;
        }
      }
    }

    // Suppression Rule: If 0 scheduled doses today, do not fire
    if (todayScheduled == 0) return;

    final todayMissed = math.max(0, todayScheduled - todayLogged - todaySkipped);

    String title;
    String body;

    if (todayMissed == 0) {
      title = 'Daily Summary: $todayLogged/$todayScheduled Complete';
      body = '$todayLogged/$todayScheduled today. Clean day. Rest well.';
    } else if (todayMissed == 1) {
      title = 'Daily Summary: $todayLogged/$todayScheduled Logged';
      body = '$todayLogged/$todayScheduled logged today — 1 dose still open. Tap to log before bed.';
    } else {
      title = 'Daily Summary: Evening Check-in';
      body = 'You\'ve got $todayMissed doses still open today. No pressure — just log what you can.';
    }

    const notifId = 40001;
    await _showNotification(
      id: notifId,
      title: title,
      body: body,
      payload: 'checklist',
      notificationType: WelMedNotificationType.dailySummary,
      bypassQuietHours: false,
      isDoseAlert: false,
      storageOverride: storage,
    );
    // Mark today so duplicate timer ticks don't re-fire during the window
    storage.markDailySummaryFiredToday();
  }

  // ==========================================
  // TYPE 5: WEEKLY SUMMARY NOTIFICATION (SUNDAYS 6:00 PM)
  // ==========================================

  Future<void> checkWeeklySummary(StorageService storage, DateTime now) async {
    // Sunday is weekday 7 in Dart DateTime
    if (now.weekday != DateTime.sunday) return;
    if (now.hour != 18 || now.minute > 3) return;

    // Guard: fire at most once per ISO week — prevents duplicate firings
    // if the 60s timer evaluates multiple times during the 3-minute window.
    final now2 = DateTime.now();
    final weekNum = StorageService.isoWeekNumber(now2);
    final thisWeekKey = '${now2.year}-W${weekNum.toString().padLeft(2, '0')}';
    if (storage.lastWeeklySummaryDate == thisWeekKey) return;

    final activeMeds = storage.activeMedicines;
    if (activeMeds.isEmpty) return;

    final intel = storage.intelligence;
    final totalWeek = intel.totalDosesThisWeek;
    final takenWeek = intel.takenDosesThisWeek;
    if (totalWeek == 0) return;

    final pct = (takenWeek / totalWeek * 100).round();

    String trendCopy;
    if (pct >= 85) {
      trendCopy = '$pct% adherence this week. That\'s the kind of consistency that shows up in clinical outcomes.';
    } else if (pct >= 70) {
      trendCopy = '$pct% adherence this week. Solid effort — let\'s keep building momentum next week.';
    } else {
      trendCopy = '$pct% this week. No judgment — just flagging it. Anything getting in the way?';
    }

    const notifId = 50001;
    await _showNotification(
      id: notifId,
      title: 'Weekly Adherence Trend',
      body: trendCopy,
      payload: 'overall', // Deep link to OVERALL 90-day heatmap
      notificationType: WelMedNotificationType.weeklySummary,
      bypassQuietHours: false,
      isDoseAlert: false,
      storageOverride: storage,
    );
    // Mark this week so duplicate timer ticks don't re-fire during the window
    storage.markWeeklySummaryFiredThisWeek();
  }

  // ==========================================
  // TYPE 6 & 8: STREAK MILESTONE & GOOGLE REVIEW PROMPT
  // ==========================================

  /// Called immediately upon logging a dose
  Future<void> evaluateStreakMilestone(StorageService storage) async {
    final intel = storage.intelligence;
    final streak = intel.currentStreakDays;
    const thresholds = [7, 14, 30, 60, 90];

    for (final t in thresholds) {
      if (streak >= t && !storage.achievedMilestones.contains(t)) {
        await storage.recordMilestoneAchieved(t);

        // Milestone celebratory copy
        String copy;
        switch (t) {
          case 7:
            copy = '7 days straight. First full week done!';
            break;
          case 14:
            copy = '14 consecutive days. Your routine is becoming second nature.';
            break;
          case 30:
            copy = '30-day milestone reached! A full month of adherence excellence.';
            break;
          case 60:
            copy = '60 days uninterrupted! Extraordinary dedication to your regimen.';
            break;
          case 90:
            copy = '90-day mastery! Full cycle completed with clinical consistency.';
            break;
          default:
            copy = '$t days straight. Outstanding progress!';
        }

        await _showNotification(
          id: 60000 + t,
          title: 'Streak Milestone: $t Days',
          body: copy,
          payload: 'checklist',
          notificationType: WelMedNotificationType.streakMilestone,
          bypassQuietHours: true,
          isDoseAlert: false,
          storageOverride: storage,
        );

        // Type 8: Google Review Prompt (Gated at 30+ days, only once)
        if (t >= 30 && !storage.reviewPromptShown) {
          await storage.markReviewPromptShown();
          await Future.delayed(const Duration(seconds: 4));
          await _showNotification(
            id: 80001,
            title: 'Enjoying WelMed?',
            body: 'You\'ve maintained a $t-day streak! If WelMed has helped your routine, we\'d love your feedback.',
            payload: 'settings',
            notificationType: WelMedNotificationType.googleReviewPrompt,
            bypassQuietHours: false,
            isDoseAlert: false,
            storageOverride: storage,
          );
        }
        break; // Only fire one milestone per dose save
      }
    }
  }

  // ==========================================
  // TYPE 7: COURSE-ENDING / REFILL ALERT (2 DAYS REMAINING)
  // ==========================================

  Future<void> checkRefillAlerts(StorageService storage, DateTime now) async {
    if (isInQuietHours(storage, time: now)) return;

    for (final med in storage.activeMedicines) {
      if (med.refillAlertSent) continue;

      final elapsedDays = now.difference(med.startDate).inDays;
      final remainingDays = med.durationDays - elapsedDays;

      if (remainingDays <= 2 && remainingDays >= 0) {
        String alertBody;
        if (med.category == MedicineCategory.infectionAntibiotic) {
          alertBody = '${med.name} course ends in $remainingDays days — finish the full course even if you\'re feeling better.';
        } else {
          alertBody = 'Your ${med.name} supply has $remainingDays days left — consider contacting your pharmacy for a refill.';
        }

        await _showNotification(
          id: _notifId('refill_${med.id}'),
          title: 'Refill Notice: ${med.name}',
          body: alertBody,
          payload: 'checklist',
          notificationType: WelMedNotificationType.courseRefillAlert,
          bypassQuietHours: false,
          isDoseAlert: false,
          storageOverride: storage,
        );

        // Mark refill alert sent
        final updatedMed = med.copyWith(refillAlertSent: true);
        await storage.addMedicine(updatedMed); // updates list
      }
    }
  }

  // ==========================================
  // TYPE 9: RE-ENGAGEMENT / INACTIVITY (3 CONSECUTIVE DAYS SILENT)
  // ==========================================

  Future<void> checkInactivityReengagement(StorageService storage, DateTime now) async {
    if (storage.activeMedicines.isEmpty) return;
    if (storage.reengagementCount >= 2) return; // Hard cap at 2 attempts
    if (isInQuietHours(storage, time: now)) return;

    final lastOpen = storage.lastAppOpen;
    if (lastOpen == null) return;

    final daysSinceOpen = now.difference(lastOpen).inDays;

    if (daysSinceOpen >= 3 && storage.reengagementCount == 0) {
      await storage.incrementReengagementCount();
      await _showNotification(
        id: 90001,
        title: 'Checking in on you',
        body: 'Haven\'t seen you in a few days — your medicines are still scheduled. Want a quick refresher on where things stand?',
        payload: 'checklist',
        notificationType: WelMedNotificationType.reengagementInactivity,
        bypassQuietHours: false,
        isDoseAlert: false,
        storageOverride: storage,
      );
    } else if (daysSinceOpen >= 7 && storage.reengagementCount == 1) {
      // 4 days after first attempt (day 7 total)
      await storage.incrementReengagementCount();
      await _showNotification(
        id: 90002,
        title: 'WelMed Sanctuary',
        body: 'Whenever you\'re ready, your medication schedule and records remain safely stored here.',
        payload: 'checklist',
        notificationType: WelMedNotificationType.reengagementInactivity,
        bypassQuietHours: false,
        isDoseAlert: false,
        storageOverride: storage,
      );
    }
  }

  // ==========================================
  // MASTER EVALUATION DISPATCHER
  // ==========================================

  /// Evaluates all notification triggers sequentially against the current local state.
  /// Sequential (not concurrent) to avoid race conditions on the daily non-dose cap counter.
  Future<void> evaluateAllTriggers() async {
    if (_evaluating) return;
    _evaluating = true;
    try {
      final storage = StorageService();
      if (!storage.hasCompletedOnboarding) return;
      final now = DateTime.now();

      // 1. Upcoming & due dose reminders (sync — no async I/O inside)
      checkDoseReminders(storage, now);

      // 2. Late dose escalation (sync — no async I/O inside)
      checkLateDoseEscalation(storage, now);

      // 4. Daily summary — async; await so daily cap counter is accurate for next types
      await checkDailySummary(storage, now);

      // 5. Weekly summary — async; await to keep sequential ordering
      await checkWeeklySummary(storage, now);

      // 7. Refill alerts — async (calls storage.addMedicine); await to avoid mid-rebuild side-effects
      await checkRefillAlerts(storage, now);

      // 9. Inactivity re-engagement — async (checks DateTime, fires notif); await for safety
      await checkInactivityReengagement(storage, now);
    } catch (e) {
      debugPrint('[WelMed] evaluateAllTriggers error (non-fatal): $e');
    } finally {
      _evaluating = false;
    }
  }

  // ==========================================
  // MANUAL TEST PREVIEW (FOR SETTINGS SCREEN)
  // ==========================================

  /// Canned test-notification content keyed by type.
  static const _testData = <WelMedNotificationType, _TestNotif>{
    WelMedNotificationType.doseReminderUpcoming: (
      title: 'Upcoming: Lisinopril (10 mg)',
      body: 'Scheduled in 5 minutes at 8:00 AM. Note: With food.',
      payload: 'checklist',
      isDoseAlert: true,
    ),
    WelMedNotificationType.doseReminderDue: (
      title: 'Time for Lisinopril (10 mg)',
      body: 'Instructions: With food. Keep your blood pressure steady.',
      payload: 'checklist',
      isDoseAlert: true,
    ),
    WelMedNotificationType.lateDoseEscalation: (
      title: 'Waiting for you: Metformin',
      body: 'Your 2:00 PM dose is still waiting. No rush — log it whenever you\'re ready.',
      payload: 'checklist',
      isDoseAlert: true,
    ),
    WelMedNotificationType.dailySummary: (
      title: 'Daily Summary: 3/3 Complete',
      body: '3/3 today. Clean day. Rest well.',
      payload: 'checklist',
      isDoseAlert: false,
    ),
    WelMedNotificationType.weeklySummary: (
      title: 'Weekly Adherence Trend',
      body: '91% this week. Seventh week above 85% — consistency that matters.',
      payload: 'overall',
      isDoseAlert: false,
    ),
    WelMedNotificationType.streakMilestone: (
      title: 'Streak Milestone: 7 Days',
      body: '7 days straight. First full week done!',
      payload: 'checklist',
      isDoseAlert: false,
    ),
    WelMedNotificationType.courseRefillAlert: (
      title: 'Refill Notice: Amoxicillin',
      body: 'Amoxicillin course ends in 2 days — finish the full course even if you feel better.',
      payload: 'checklist',
      isDoseAlert: false,
    ),
    WelMedNotificationType.googleReviewPrompt: (
      title: 'Enjoying WelMed?',
      body: 'You\'ve maintained a 30-day streak! If WelMed has helped your routine, we\'d love your feedback.',
      payload: 'settings',
      isDoseAlert: false,
    ),
    WelMedNotificationType.reengagementInactivity: (
      title: 'Checking in on you',
      body: 'Haven\'t seen you in a few days — your medicines are still scheduled. Want a quick refresher?',
      payload: 'checklist',
      isDoseAlert: false,
    ),
  };

  Future<void> testNotification(WelMedNotificationType type) async {
    if (type == WelMedNotificationType.feelingCheckIn) return;

    final data = _testData[type];
    if (data == null) return;

    final notifId = DateTime.now().millisecondsSinceEpoch % 100000;
    await _showNotification(
      id: notifId,
      title: data.title,
      body: data.body,
      payload: data.payload,
      notificationType: type,
      bypassQuietHours: true,
      isDoseAlert: data.isDoseAlert,
    );
  }
}
