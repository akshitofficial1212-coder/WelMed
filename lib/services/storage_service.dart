import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import 'intelligence_service.dart';
import 'notification_service.dart';
import 'windows_scheduler_service.dart';

class StorageService extends ChangeNotifier {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final _uuid = const Uuid();
  late SharedPreferences _prefs;
  bool _initialized = false;

  final AdherenceEngine _adherenceEngine = const AdherenceEngine();
  IntelligenceSnapshot? _cachedSnapshot;

  PatientProfile _patient = PatientProfile(
    uuid: 'p-001',
    name: 'Eleanor Vance',
    doctorName: 'Dr. Sarah Jenkins, MD',
    doctorCode: 'CLINIC-7704',
    medicalAdvice: 'Take morning medications before breakfast with plenty of water.',
    googleReviewUrl: '',
    clinicName: '',
    hasFetchedFromServer: false,
  );

  List<Medicine> _medicines = [];
  List<DoseRecord> _doseRecords = [];
  List<QuestionEntry> _questions = [];

  bool _hasCompletedOnboarding = false;
  bool _activationTracked = false;
  bool _isDarkMode = false;
  bool _criticalAlertsEnabled = true;
  bool _hapticFeedbackEnabled = true;
  bool _lowEndDeviceMode = false;

  // --- Notification System Preferences & Tracking ---
  bool _notificationsEnabled = true;
  String _windDownTime = '21:00'; // Default 9:00 PM
  String _quietHoursStart = '22:00'; // Default 10:00 PM
  String _quietHoursEnd = '07:00'; // Default 7:00 AM
  Set<int> _achievedMilestones = {};
  bool _reviewPromptShown = false;
  int _reengagementCount = 0;
  DateTime? _lastAppOpen;
  int _dailyNonDoseNotifCount = 0;
  String _lastDailyNotifResetDate = '';

  /// Guard: prevents the daily summary from re-firing within the same calendar day.
  String _lastDailySummaryDate = '';

  /// Guard: prevents the weekly summary from re-firing within the same ISO week.
  String _lastWeeklySummaryDate = '';

  /// Guard: prevents autoSkip from running more than once per calendar day.
  String _lastAutoSkipDate = '';

  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  bool get isDarkMode => _isDarkMode;
  bool get criticalAlertsEnabled => _criticalAlertsEnabled;
  bool get hapticFeedbackEnabled => _hapticFeedbackEnabled;
  bool get lowEndDeviceMode => _lowEndDeviceMode;
  bool get activationTracked => _activationTracked;

  Future<void> markActivationTracked() async {
    _activationTracked = true;
    await _prefs.setBool('welmed_activation_tracked', true);
  }

  bool get notificationsEnabled => _notificationsEnabled;
  String get windDownTime => _windDownTime;
  String get quietHoursStart => _quietHoursStart;
  String get quietHoursEnd => _quietHoursEnd;
  Set<int> get achievedMilestones => Set.unmodifiable(_achievedMilestones);
  bool get reviewPromptShown => _reviewPromptShown;
  int get reengagementCount => _reengagementCount;
  DateTime? get lastAppOpen => _lastAppOpen;
  int get dailyNonDoseNotifCount => _dailyNonDoseNotifCount;

  /// Date string ('yyyy-MM-dd') when the daily summary was last fired. Empty = never.
  String get lastDailySummaryDate => _lastDailySummaryDate;

  /// Marks today as the date when the daily summary was fired.
  /// Persisted to SharedPreferences so background workers and cold starts
  /// don't re-fire within the same calendar day.
  void markDailySummaryFiredToday() {
    _lastDailySummaryDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _prefs.setString('welmed_last_daily_summary_date', _lastDailySummaryDate);
  }

  /// ISO week key ('yyyy-Www') when the weekly summary was last fired. Empty = never.
  String get lastWeeklySummaryDate => _lastWeeklySummaryDate;

  /// Marks the current ISO week as already having received the weekly summary.
  /// Uses ISO 8601 week numbering (week 1 = week containing first Thursday).
  /// Persisted to SharedPreferences for background worker consistency.
  void markWeeklySummaryFiredThisWeek() {
    final now = DateTime.now();
    final weekNum = isoWeekNumber(now);
    _lastWeeklySummaryDate = '${now.year}-W${weekNum.toString().padLeft(2, '0')}';
    _prefs.setString('welmed_last_weekly_summary_date', _lastWeeklySummaryDate);
  }

  /// Compute ISO 8601 week number. Week 1 is the week containing the first
  /// Thursday of the year (equivalently, the week containing January 4th).
  static int isoWeekNumber(DateTime date) {
    // Find the Thursday of the current week
    final thursday = date.add(Duration(days: DateTime.thursday - date.weekday));
    // ISO year starts on the Monday of the week containing Jan 4
    final jan4 = DateTime(thursday.year, 1, 4);
    final jan4Monday = jan4.subtract(Duration(days: jan4.weekday - 1));
    return ((thursday.difference(jan4Monday).inDays) ~/ 7) + 1;
  }


  void toggleNotifications(bool val) {
    _notificationsEnabled = val;
    _prefs.setBool('welmed_notif_enabled', val);
    NotificationService().rescheduleAllExactAlarms();
    // Sync Windows OS-level Task Scheduler job with the user's preference
    if (!kIsWeb && Platform.isWindows) {
      if (val) {
        WindowsSchedulerService.initialize(); // re-registers the task
      } else {
        WindowsSchedulerService.unregister(); // removes the task entirely
      }
    }
    notifyListeners();
  }

  void setWindDownTime(String timeStr) {
    _windDownTime = timeStr;
    _prefs.setString('welmed_wind_down_time', timeStr);
    notifyListeners();
  }

  void setQuietHours({required String start, required String end}) {
    _quietHoursStart = start;
    _quietHoursEnd = end;
    _prefs.setString('welmed_quiet_hours_start', start);
    _prefs.setString('welmed_quiet_hours_end', end);
    notifyListeners();
  }

  Future<void> recordMilestoneAchieved(int days) async {
    _achievedMilestones.add(days);
    await _prefs.setStringList(
      'welmed_achieved_milestones',
      _achievedMilestones.map((m) => m.toString()).toList(),
    );
  }

  Future<void> markReviewPromptShown() async {
    _reviewPromptShown = true;
    await _prefs.setBool('welmed_review_prompt_shown', true);
  }

  Future<void> incrementReengagementCount() async {
    _reengagementCount++;
    await _prefs.setInt('welmed_reengagement_count', _reengagementCount);
  }

  Future<void> recordAppOpen() async {
    _lastAppOpen = DateTime.now();
    _reengagementCount = 0; // Reset consecutive re-engagement count upon opening
    await _prefs.setString('welmed_last_app_open', _lastAppOpen!.toIso8601String());
    await _prefs.setInt('welmed_reengagement_count', 0);
  }

  /// Check if a non-dose notification can fire under daily cap (max 2/day)
  bool canFireNonDoseNotification() {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (_lastDailyNotifResetDate != todayStr) {
      _dailyNonDoseNotifCount = 0;
      _lastDailyNotifResetDate = todayStr;
      _prefs.setString('welmed_daily_notif_reset_date', todayStr);
      _prefs.setInt('welmed_daily_notif_count', 0);
    }
    return _dailyNonDoseNotifCount < 2;
  }

  Future<void> incrementDailyNonDoseNotification() async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (_lastDailyNotifResetDate != todayStr) {
      _dailyNonDoseNotifCount = 0;
      _lastDailyNotifResetDate = todayStr;
    }
    _dailyNonDoseNotifCount++;
    await _prefs.setString('welmed_daily_notif_reset_date', todayStr);
    await _prefs.setInt('welmed_daily_notif_count', _dailyNonDoseNotifCount);
  }

  void toggleDarkMode(bool val) {
    _isDarkMode = val;
    _prefs.setBool('welmed_dark_mode', val);
    notifyListeners();
  }

  void toggleCriticalAlerts(bool val) {
    _criticalAlertsEnabled = val;
    _prefs.setBool('welmed_critical_alerts', val);
    notifyListeners();
  }

  void toggleHapticFeedback(bool val) {
    _hapticFeedbackEnabled = val;
    _prefs.setBool('welmed_haptic_feedback', val);
    notifyListeners();
  }

  void toggleLowEndDeviceMode(bool val) {
    _lowEndDeviceMode = val;
    _prefs.setBool('welmed_low_end_device_mode', val);
    notifyListeners();
  }

  PatientProfile get patient => _patient;
  set patient(PatientProfile p) {
    _patient = p;
    _hasCompletedOnboarding = true;
    _prefs.setBool('welmed_onboarded', true);
    _persistAll();
    notifyListeners();
  }
  List<Medicine> get medicines => List.unmodifiable(_medicines);
  List<Medicine> get activeMedicines => _medicines.where((m) => !m.isArchived).toList();
  List<DoseRecord> get doseRecords => List.unmodifiable(_doseRecords);
  List<QuestionEntry> get questions => List.unmodifiable(_questions);

  /// Single source of truth: unified IntelligenceSnapshot computed once per data change
  IntelligenceSnapshot get intelligence {
    _cachedSnapshot ??= _adherenceEngine.computeSnapshot(
      medicines: _medicines,
      doseRecords: _doseRecords,
    );
    return _cachedSnapshot!;
  }

  void _invalidateIntelligenceCache() {
    _cachedSnapshot = null;
  }

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();

    _hasCompletedOnboarding = _prefs.getBool('welmed_onboarded') ?? false;
    _isDarkMode = _prefs.getBool('welmed_dark_mode') ?? false;
    _criticalAlertsEnabled = _prefs.getBool('welmed_critical_alerts') ?? true;
    _hapticFeedbackEnabled = _prefs.getBool('welmed_haptic_feedback') ?? true;
    _lowEndDeviceMode = _prefs.getBool('welmed_low_end_device_mode') ?? false;
    _activationTracked = _prefs.getBool('welmed_activation_tracked') ?? false;

    // Load notification preferences
    _notificationsEnabled = _prefs.getBool('welmed_notif_enabled') ?? true;
    _windDownTime = _prefs.getString('welmed_wind_down_time') ?? '21:00';
    _quietHoursStart = _prefs.getString('welmed_quiet_hours_start') ?? '22:00';
    _quietHoursEnd = _prefs.getString('welmed_quiet_hours_end') ?? '07:00';
    final storedMilestones = _prefs.getStringList('welmed_achieved_milestones');
    if (storedMilestones != null) {
      _achievedMilestones = storedMilestones.map((s) => int.tryParse(s) ?? 0).where((s) => s > 0).toSet();
    }
    _reviewPromptShown = _prefs.getBool('welmed_review_prompt_shown') ?? false;
    _reengagementCount = _prefs.getInt('welmed_reengagement_count') ?? 0;
    final lastOpenStr = _prefs.getString('welmed_last_app_open');
    if (lastOpenStr != null) {
      _lastAppOpen = DateTime.tryParse(lastOpenStr);
    }
    _dailyNonDoseNotifCount = _prefs.getInt('welmed_daily_notif_count') ?? 0;
    _lastDailyNotifResetDate = _prefs.getString('welmed_daily_notif_reset_date') ?? '';
    _lastDailySummaryDate = _prefs.getString('welmed_last_daily_summary_date') ?? '';
    _lastWeeklySummaryDate = _prefs.getString('welmed_last_weekly_summary_date') ?? '';
    final storedPatient = _prefs.getString('welmed_patient');
    if (storedPatient != null) {
      try {
        _patient = PatientProfile.fromJson(jsonDecode(storedPatient));
      } catch (_) {}
    }
    final storedMedicines = _prefs.getString('welmed_medicines');
    final storedDoses = _prefs.getString('welmed_doses');
    final storedQuestions = _prefs.getString('welmed_questions');

    if (storedMedicines != null) {
      try {
        _medicines = (jsonDecode(storedMedicines) as List)
            .map((item) => Medicine.fromJson(item))
            .toList();
      } catch (_) {}
    }
    if (storedDoses != null) {
      try {
        _doseRecords = (jsonDecode(storedDoses) as List)
            .map((item) => DoseRecord.fromJson(item))
            .toList();
      } catch (_) {}
    }
    if (storedQuestions != null) {
      try {
        _questions = (jsonDecode(storedQuestions) as List)
            .map((item) => QuestionEntry.fromJson(item))
            .toList();
      } catch (_) {}
    }

    _initialized = true;
    await autoSkipUnloggedDosesAfter24Hours();
    notifyListeners();
  }

  Future<void> _persistAll() async {
    _invalidateIntelligenceCache();
    await _prefs.setString(
      'welmed_patient',
      jsonEncode(_patient.toJson()),
    );
    await _prefs.setString(
      'welmed_medicines',
      jsonEncode(_medicines.map((m) => m.toJson()).toList()),
    );
    await _prefs.setString(
      'welmed_doses',
      jsonEncode(_doseRecords.map((d) => d.toJson()).toList()),
    );
    await _prefs.setString(
      'welmed_questions',
      jsonEncode(_questions.map((q) => q.toJson()).toList()),
    );
  }

  // --- CRUD Operations ---

  Future<void> logDose({
    required String medicineId,
    required DateTime scheduledTime,
    required DateTime recordedTime,
    required DoseStatus status,
    String notes = '',
    int? feelingScore,
    bool isUnscheduled = false,
  }) async {
    final record = DoseRecord(
      id: _uuid.v4(),
      medicineId: medicineId,
      scheduledTime: scheduledTime,
      recordedTime: recordedTime,
      status: status,
      clinicalNotes: notes,
      feelingScore: feelingScore,
      isUnscheduled: isUnscheduled,
    );

    _doseRecords.add(record);
    await _persistAll();
    notifyListeners();
  }

  Future<void> addMedicine(Medicine med) async {
    final existingIndex = _medicines.indexWhere((m) => m.id == med.id);
    if (existingIndex >= 0) {
      _medicines[existingIndex] = med;
    } else {
      _medicines.add(med);
    }
    await _persistAll();
    NotificationService().rescheduleAllExactAlarms();
    notifyListeners();
  }

  Future<void> addMedicines(List<Medicine> meds) async {
    for (final med in meds) {
      final existingIndex = _medicines.indexWhere((m) => m.id == med.id || m.name.toLowerCase() == med.name.toLowerCase());
      if (existingIndex >= 0) {
        _medicines[existingIndex] = med;
      } else {
        _medicines.add(med);
      }
    }
    await _persistAll();
    NotificationService().rescheduleAllExactAlarms();
    notifyListeners();
  }

  /// Marks onboarding as complete and persists the flag.
  Future<void> completeOnboarding() async {
    _hasCompletedOnboarding = true;
    await _prefs.setBool('welmed_onboarded', true);
    notifyListeners();
  }

  /// Automatically marks any past doses scheduled > 24 hours ago as skipped if they were never logged.
  /// As clinically specified: if the dose remains unlogged for 24 hours, it is considered to be skipped.
  /// Guard: runs at most once per calendar day (in-memory) to avoid redundant O(days×meds×times) scans.
  Future<int> autoSkipUnloggedDosesAfter24Hours() async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (_lastAutoSkipDate == todayStr) return 0; // Already ran today
    _lastAutoSkipDate = todayStr;


    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(hours: 24));
    int autoSkippedCount = 0;

    // Pre-build a Set of all already-logged slot keys for O(1) lookup
    final loggedKeys = <String>{};
    for (final r in _doseRecords) {
      final s = r.scheduledTime;
      loggedKeys.add('${r.medicineId}|${s.year}|${s.month}|${s.day}|${s.hour}|${s.minute}');
    }

    for (final med in activeMedicines) {
      final start = med.startDate.isBefore(now.subtract(const Duration(days: 30)))
          ? now.subtract(const Duration(days: 30))
          : med.startDate;

      DateTime cursor = DateTime(start.year, start.month, start.day);
      final yesterday = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));

      while (!cursor.isAfter(yesterday)) {
        for (final timeStr in med.scheduleTimes) {
          final parts = timeStr.split(':');
          if (parts.length < 2) continue;
          final hour = int.tryParse(parts[0]) ?? 0;
          final minute = int.tryParse(parts[1]) ?? 0;
          final scheduledTime = DateTime(cursor.year, cursor.month, cursor.day, hour, minute);

          if (scheduledTime.isBefore(cutoff)) {
            final key = '${med.id}|${scheduledTime.year}|${scheduledTime.month}|${scheduledTime.day}|${scheduledTime.hour}|${scheduledTime.minute}';
            if (!loggedKeys.contains(key)) {
              final record = DoseRecord(
                id: _uuid.v4(),
                medicineId: med.id,
                scheduledTime: scheduledTime,
                recordedTime: scheduledTime.add(const Duration(hours: 24)),
                status: DoseStatus.skipped,
                clinicalNotes: 'Auto-marked skipped (unlogged for 24+ hours)',
                isUnscheduled: false,
              );
              _doseRecords.add(record);
              // Also add to the in-loop set so sibling times on the same slot aren't double-added
              loggedKeys.add(key);
              autoSkippedCount++;
            }
          }
        }
        cursor = cursor.add(const Duration(days: 1));
      }
    }

    if (autoSkippedCount > 0) {
      await _persistAll();
      NotificationService().rescheduleAllExactAlarms();
      notifyListeners();
    }
    return autoSkippedCount;
  }

  /// Returns all missed or skipped doses from today and the previous 48 hours for review.
  List<DoseRecord> getRecentMissedAndSkippedDoses() {
    final now = DateTime.now();
    final windowStart = now.subtract(const Duration(hours: 48));
    return _doseRecords.where((r) =>
      (r.status == DoseStatus.skipped || r.status == DoseStatus.missed) &&
      r.scheduledTime.isAfter(windowStart)
    ).toList()
      ..sort((a, b) => b.scheduledTime.compareTo(a.scheduledTime));
  }

  Future<void> archiveMedicine(String id) async {
    final idx = _medicines.indexWhere((m) => m.id == id);
    if (idx != -1) {
      final old = _medicines[idx];
      // Bug fix: preserve ALL fields including category and refillAlertSent,
      // which were previously silently dropped to their defaults.
      _medicines[idx] = Medicine(
        id: old.id,
        name: old.name,
        doseAmount: old.doseAmount,
        doseUnit: old.doseUnit,
        formVisual: old.formVisual,
        scheduleTimes: old.scheduleTimes,
        durationDays: old.durationDays,
        specialInstructions: old.specialInstructions,
        startDate: old.startDate,
        clinicalExplanation: old.clinicalExplanation,
        category: old.category,           // ← was silently dropped
        refillAlertSent: old.refillAlertSent, // ← was silently dropped
        isArchived: true,
      );
      await _persistAll();
      NotificationService().rescheduleAllExactAlarms();
      notifyListeners();
    }
  }

  Future<void> addQuestion({
    required QuestionType type,
    String? medicineId,
    required String text,
  }) async {
    _questions.insert(
      0,
      QuestionEntry(
        id: _uuid.v4(),
        type: type,
        medicineId: medicineId,
        text: text,
        timestamp: DateTime.now(),
      ),
    );
    await _persistAll();
    notifyListeners();
  }

  // --- Adherence Analytics (Computed dynamically from real dose records & schedules) ---

  double computeAdherenceRate({int days = 7, String? medicineId}) {
    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: days));

    final targetMeds = _medicines.where((m) => !m.isArchived && (medicineId == null || m.id == medicineId)).toList();
    if (targetMeds.isEmpty) {
      final windowRecords = _doseRecords.where((d) => (medicineId == null || d.medicineId == medicineId) && d.scheduledTime.isAfter(cutoff)).toList();
      if (windowRecords.isEmpty) return 0.0;
      final taken = windowRecords.where((d) => d.status == DoseStatus.taken || d.status == DoseStatus.late).length;
      return (taken / windowRecords.length) * 100.0;
    }

    int expectedDoses = 0;
    int takenDoses = 0;

    for (final med in targetMeds) {
      final start = med.startDate.isAfter(cutoff) ? med.startDate : cutoff;
      final totalDays = now.difference(start).inDays;
      for (int i = 0; i <= totalDays; i++) {
        final day = DateTime(start.year, start.month, start.day).add(Duration(days: i));
        if (day.isAfter(now)) continue;

        for (final timeStr in med.scheduleTimes) {
          final parts = timeStr.split(':');
          if (parts.length < 2) continue;
          final sched = DateTime(day.year, day.month, day.day, int.parse(parts[0]), int.parse(parts[1]));
          if (sched.isBefore(now)) {
            expectedDoses++;
            final logged = _doseRecords.any((d) =>
              d.medicineId == med.id &&
              d.scheduledTime.year == sched.year &&
              d.scheduledTime.month == sched.month &&
              d.scheduledTime.day == sched.day &&
              d.scheduledTime.hour == sched.hour &&
              d.scheduledTime.minute == sched.minute &&
              (d.status == DoseStatus.taken || d.status == DoseStatus.late));
            if (logged) {
              takenDoses++;
            }
          }
        }
      }
    }

    final unscheduledInWindow = _doseRecords.where((d) =>
      d.isUnscheduled &&
      (medicineId == null || d.medicineId == medicineId) &&
      d.recordedTime.isAfter(cutoff) &&
      (d.status == DoseStatus.taken || d.status == DoseStatus.late)
    ).length;
    takenDoses += unscheduledInWindow;
    expectedDoses += unscheduledInWindow;

    if (expectedDoses == 0) {
      final windowRecords = _doseRecords.where((d) => (medicineId == null || d.medicineId == medicineId) && d.scheduledTime.isAfter(cutoff)).toList();
      if (windowRecords.isEmpty) return 0.0;
      final taken = windowRecords.where((d) => d.status == DoseStatus.taken || d.status == DoseStatus.late).length;
      return (taken / windowRecords.length) * 100.0;
    }

    return ((takenDoses / expectedDoses) * 100.0).clamp(0.0, 100.0);
  }

  int get currentStreakDays {
    final activeMeds = activeMedicines;
    if (activeMeds.isEmpty && _doseRecords.isEmpty) return 0;

    int streak = 0;
    final now = DateTime.now();

    for (int day = 0; day < 90; day++) {
      final d = now.subtract(Duration(days: day));
      final dateOnly = DateTime(d.year, d.month, d.day);

      int dayExpected = 0;
      int dayTaken = 0;

      for (final med in activeMeds) {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (dateOnly.isBefore(medStart)) continue;

        for (final timeStr in med.scheduleTimes) {
          final parts = timeStr.split(':');
          if (parts.length < 2) continue;
          final sched = DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
          if (sched.isBefore(now)) {
            dayExpected++;
            final isTaken = _doseRecords.any((r) =>
              r.medicineId == med.id &&
              r.scheduledTime.year == sched.year &&
              r.scheduledTime.month == sched.month &&
              r.scheduledTime.day == sched.day &&
              r.scheduledTime.hour == sched.hour &&
              r.scheduledTime.minute == sched.minute &&
              (r.status == DoseStatus.taken || r.status == DoseStatus.late));
            if (isTaken) dayTaken++;
          }
        }
      }

      final recordedOnDay = _doseRecords.where((r) =>
        r.scheduledTime.year == d.year &&
        r.scheduledTime.month == d.month &&
        r.scheduledTime.day == d.day
      ).toList();

      if (dayExpected == 0 && recordedOnDay.isNotEmpty) {
        dayExpected = recordedOnDay.length;
        dayTaken = recordedOnDay.where((r) => r.status == DoseStatus.taken || r.status == DoseStatus.late).length;
      }

      if (day == 0 && dayExpected == 0) {
        continue;
      }

      if (dayExpected == 0) {
        break;
      }

      if (dayTaken / dayExpected >= 0.70) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  List<double> get90DayAdherenceGrid() {
    final now = DateTime.now();
    final List<double> grid = [];
    final activeMeds = activeMedicines;

    for (int day = 89; day >= 0; day--) {
      final d = now.subtract(Duration(days: day));
      final dateOnly = DateTime(d.year, d.month, d.day);

      int expected = 0;
      int taken = 0;

      for (final med in activeMeds) {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (dateOnly.isBefore(medStart)) continue;

        for (final timeStr in med.scheduleTimes) {
          final parts = timeStr.split(':');
          if (parts.length < 2) continue;
          final sched = DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
          if (sched.isBefore(now)) {
            expected++;
            final isTaken = _doseRecords.any((r) =>
              r.medicineId == med.id &&
              r.scheduledTime.year == sched.year &&
              r.scheduledTime.month == sched.month &&
              r.scheduledTime.day == sched.day &&
              r.scheduledTime.hour == sched.hour &&
              r.scheduledTime.minute == sched.minute &&
              (r.status == DoseStatus.taken || r.status == DoseStatus.late));
            if (isTaken) taken++;
          }
        }
      }

      if (expected == 0) {
        final dayRecords = _doseRecords.where((r) =>
          r.scheduledTime.year == d.year &&
          r.scheduledTime.month == d.month &&
          r.scheduledTime.day == d.day
        ).toList();
        if (dayRecords.isEmpty) {
          grid.add(0.0);
        } else {
          final t = dayRecords.where((r) => r.status == DoseStatus.taken || r.status == DoseStatus.late).length;
          grid.add((t / dayRecords.length).clamp(0.0, 1.0));
        }
      } else {
        grid.add((taken / expected).clamp(0.0, 1.0));
      }
    }
    return grid;
  }

  List<bool?> getWeeklyStripForMedicine(String medicineId) {
    final now = DateTime.now();
    final List<bool?> strip = [];
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final med = _medicines.where((m) => m.id == medicineId).firstOrNull;

    for (int i = 0; i < 7; i++) {
      final d = monday.add(Duration(days: i));
      if (d.isAfter(now)) {
        strip.add(null);
      } else {
        if (med != null) {
          final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
          if (d.isBefore(medStart)) {
            strip.add(null);
            continue;
          }
          int expected = 0;
          int taken = 0;
          for (final timeStr in med.scheduleTimes) {
            final parts = timeStr.split(':');
            if (parts.length < 2) continue;
            final sched = DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
            if (sched.isBefore(now)) {
              expected++;
              final isTaken = _doseRecords.any((r) =>
                r.medicineId == med.id &&
                r.scheduledTime.year == sched.year &&
                r.scheduledTime.month == sched.month &&
                r.scheduledTime.day == sched.day &&
                r.scheduledTime.hour == sched.hour &&
                r.scheduledTime.minute == sched.minute &&
                (r.status == DoseStatus.taken || r.status == DoseStatus.late));
              if (isTaken) taken++;
            }
          }
          if (expected == 0) {
            strip.add(null);
          } else {
            strip.add(taken >= expected);
          }
        } else {
          strip.add(null);
        }
      }
    }
    return strip;
  }

  // Feeling score correlation
  String getFeelingCorrelationSummary(String medicineId) {
    final recordsWithFeeling = _doseRecords
        .where((r) => r.medicineId == medicineId && r.feelingScore != null)
        .toList();

    if (recordsWithFeeling.isEmpty) return 'Stable';

    final avg = recordsWithFeeling.map((r) => r.feelingScore!).reduce((a, b) => a + b) /
        recordsWithFeeling.length;

    if (avg >= 4.0) return 'Improving';
    if (avg >= 3.0) return 'Stable';
    return 'Variable';
  }

  // Real helper properties for screens
  int get totalDosesThisWeek {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    int count = 0;
    for (final med in activeMedicines) {
      final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
      final start = medStart.isAfter(monday) ? medStart : monday;
      final days = now.difference(start).inDays;
      for (int i = 0; i <= days; i++) {
        final d = start.add(Duration(days: i));
        if (d.isAfter(now)) continue;
        for (final timeStr in med.scheduleTimes) {
          final parts = timeStr.split(':');
          if (parts.length < 2) continue;
          final sched = DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
          if (sched.isBefore(now)) {
            count++;
          }
        }
      }
    }
    return count;
  }

  int get takenDosesThisWeek {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    return _doseRecords.where((r) =>
      r.scheduledTime.isAfter(monday) &&
      (r.status == DoseStatus.taken || r.status == DoseStatus.late)
    ).length;
  }

  double get punctualityRate {
    final takenRecords = _doseRecords.where((r) => r.status == DoseStatus.taken || r.status == DoseStatus.late).toList();
    if (takenRecords.isEmpty) return 100.0;
    final punctual = takenRecords.where((r) => r.status == DoseStatus.taken).length;
    return (punctual / takenRecords.length) * 100.0;
  }

  int get oldestMedicineCourseDayCount {
    if (activeMedicines.isEmpty) return 0;
    final earliest = activeMedicines.map((m) => m.startDate).reduce((a, b) => a.isBefore(b) ? a : b);
    return DateTime.now().difference(earliest).inDays + 1;
  }

  List<double> getLast5DaysAdherence() {
    final now = DateTime.now();
    final List<double> list = [];
    final activeMeds = activeMedicines;

    for (int i = 4; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final dateOnly = DateTime(d.year, d.month, d.day);

      int expected = 0;
      int taken = 0;

      for (final med in activeMeds) {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (dateOnly.isBefore(medStart)) continue;

        for (final timeStr in med.scheduleTimes) {
          final parts = timeStr.split(':');
          if (parts.length < 2) continue;
          final sched = DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
          if (sched.isBefore(now)) {
            expected++;
            final isTaken = _doseRecords.any((r) =>
              r.medicineId == med.id &&
              r.scheduledTime.year == sched.year &&
              r.scheduledTime.month == sched.month &&
              r.scheduledTime.day == sched.day &&
              r.scheduledTime.hour == sched.hour &&
              r.scheduledTime.minute == sched.minute &&
              (r.status == DoseStatus.taken || r.status == DoseStatus.late));
            if (isTaken) taken++;
          }
        }
      }

      if (expected == 0) {
        final dayRecs = _doseRecords.where((r) =>
          r.scheduledTime.year == d.year &&
          r.scheduledTime.month == d.month &&
          r.scheduledTime.day == d.day
        ).toList();
        if (dayRecs.isEmpty) {
          list.add(0.0);
        } else {
          final t = dayRecs.where((r) => r.status == DoseStatus.taken || r.status == DoseStatus.late).length;
          list.add((t / dayRecs.length).clamp(0.0, 1.0));
        }
      } else {
        list.add((taken / expected).clamp(0.0, 1.0));
      }
    }
    return list;
  }

  bool isDoseTakenToday(String medicineId, String timeStr) {
    final now = DateTime.now();
    final parts = timeStr.split(':');
    if (parts.length < 2) return false;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;

    return _doseRecords.any((r) =>
      r.medicineId == medicineId &&
      r.scheduledTime.year == now.year &&
      r.scheduledTime.month == now.month &&
      r.scheduledTime.day == now.day &&
      r.scheduledTime.hour == hour &&
      r.scheduledTime.minute == minute &&
      (r.status == DoseStatus.taken || r.status == DoseStatus.late)
    );
  }

  /// Returns true if the dose has been logged with ANY status today
  /// (taken, late, skipped, or missed). Used by notification suppression
  /// so users who deliberately skip a dose stop receiving escalation reminders.
  bool isDoseLoggedToday(String medicineId, String timeStr) {
    final now = DateTime.now();
    final parts = timeStr.split(':');
    if (parts.length < 2) return false;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;

    return _doseRecords.any((r) =>
      r.medicineId == medicineId &&
      r.scheduledTime.year == now.year &&
      r.scheduledTime.month == now.month &&
      r.scheduledTime.day == now.day &&
      r.scheduledTime.hour == hour &&
      r.scheduledTime.minute == minute
    );
  }

  String getMedicineProgress(Medicine med) {
    final takenCount = _doseRecords.where((r) =>
      r.medicineId == med.id &&
      (r.status == DoseStatus.taken || r.status == DoseStatus.late)
    ).length;
    final totalExpected = med.scheduleTimes.length * med.durationDays;
    return '$takenCount/$totalExpected';
  }

  // Reset all data and settings to factory defaults
  Future<void> resetToDefaults() async {
    _medicines = [];
    _doseRecords = [];
    _questions = [];
    _hasCompletedOnboarding = false;
    _isDarkMode = false;
    _criticalAlertsEnabled = true;
    _hapticFeedbackEnabled = true;
    _notificationsEnabled = true;
    _windDownTime = '21:00';
    _quietHoursStart = '22:00';
    _quietHoursEnd = '07:00';
    _achievedMilestones = {};
    _reviewPromptShown = false;
    _reengagementCount = 0;
    _lastAppOpen = null;
    _dailyNonDoseNotifCount = 0;
    _lastDailyNotifResetDate = '';
    _patient = PatientProfile(
      uuid: 'p-001',
      name: '',
      doctorName: '',
      doctorCode: '',
      medicalAdvice: '',
      googleReviewUrl: '',
      clinicName: '',
      hasFetchedFromServer: false,
    );

    await _prefs.clear();
    _invalidateIntelligenceCache();
    notifyListeners();
  }
}
