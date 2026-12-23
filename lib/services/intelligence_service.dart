import 'dart:math' as math;
import '../models/models.dart';

/// Configuration weights for calculating overall Dose Score (PDF Section 3 & 10)
class DoseScoreConfig {
  final double completionWeight;
  final double punctualityWeight;
  final double streakWeight;

  const DoseScoreConfig({
    this.completionWeight = 0.5,
    this.punctualityWeight = 0.3,
    this.streakWeight = 0.2,
  });
}

/// A single precomputed intelligence snapshot containing all analytics for a given point in time.
/// All UI surfaces (HOME, SPECIFIC, OVERALL, Dose Score Detail) and the PDF export read
/// from this snapshot to guarantee consistency and zero drift.
class IntelligenceSnapshot {
  final double overallDoseScore; // 0 - 100
  final double overallCompletionRate; // 0 - 100 (Dose-level aggregation)
  final double overallPunctualityRate; // 0 - 100 (Based on category-specific windows)
  final double streakConsistencyRate; // 0.0 - 1.0
  final int currentStreakDays;
  final int personalBestStreakDays;
  final int takenDosesThisWeek;
  final int totalDosesThisWeek;
  final int activeMedicinesCount;
  final int oldestCourseDay;
  final String consistencyGrade; // 'A+', 'A', 'B', etc.
  final String selfComparisonText; // e.g., 'This month vs last month'
  final List<double> last5DaysAdherence; // 5 days (0.0 to 1.0)
  final List<double> ninetyDayHeatmap; // 90 items (1.0 = Full, 0.5 = Partial, 0.0 = Missed)
  final Map<String, MedicineIntelligence> medicineAnalytics; // keyed by medicineId
  final String consistencyInsightNudge;
  final String mindfulIntegrationNudge;

  const IntelligenceSnapshot({
    required this.overallDoseScore,
    required this.overallCompletionRate,
    required this.overallPunctualityRate,
    required this.streakConsistencyRate,
    required this.currentStreakDays,
    required this.personalBestStreakDays,
    required this.takenDosesThisWeek,
    required this.totalDosesThisWeek,
    required this.activeMedicinesCount,
    required this.oldestCourseDay,
    required this.consistencyGrade,
    required this.selfComparisonText,
    required this.last5DaysAdherence,
    required this.ninetyDayHeatmap,
    required this.medicineAnalytics,
    required this.consistencyInsightNudge,
    required this.mindfulIntegrationNudge,
  });

  bool get hasMedicines => activeMedicinesCount > 0;
}

/// Analytics specific to an individual medicine
class MedicineIntelligence {
  final String medicineId;
  final double adherenceRate; // 0 - 100
  final double punctualityRate; // 0 - 100
  final int currentStreakDays;
  final String moodImpactLabel; // 'Building baseline', 'Improving', 'Stable', 'Variable'
  final double? avgFeelingScore;
  final int feelingLogCount;
  final List<bool?> weeklyStrip; // 7 days Mon-Sun (true=taken, false=missed, null=future/before start)
  final String progressFraction; // e.g., '12/14'
  final String aiInsight;

  const MedicineIntelligence({
    required this.medicineId,
    required this.adherenceRate,
    required this.punctualityRate,
    required this.currentStreakDays,
    required this.moodImpactLabel,
    this.avgFeelingScore,
    required this.feelingLogCount,
    required this.weeklyStrip,
    required this.progressFraction,
    required this.aiInsight,
  });
}

/// Pure computation engine for Adherence, Punctuality, Streaks, and 3-Tier Heatmap
class AdherenceEngine {
  final DoseScoreConfig config;

  const AdherenceEngine({this.config = const DoseScoreConfig()});

  /// Computes the comprehensive intelligence snapshot across all medicines and doses.
  IntelligenceSnapshot computeSnapshot({
    required List<Medicine> medicines,
    required List<DoseRecord> doseRecords,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final activeMeds = medicines.where((m) => !m.isArchived).toList();

    // ── O(1) Dose Lookup ──────────────────────────────────────────────────────
    // Pre-index all taken/late records into a Set keyed by
    // "medicineId|year|month|day|hour|minute" so every inner-loop lookup is O(1)
    // instead of the previous O(n) doseRecords.any(...) scan executed per slot.
    final takenSet = <String>{};
    final recordMap = <String, DoseRecord>{};
    for (final r in doseRecords) {
      if (r.status == DoseStatus.taken || r.status == DoseStatus.late) {
        final key =
            '${r.medicineId}|${r.scheduledTime.year}|${r.scheduledTime.month}|'
            '${r.scheduledTime.day}|${r.scheduledTime.hour}|${r.scheduledTime.minute}';
        takenSet.add(key);
        recordMap.putIfAbsent(key, () => r);
      }
    }
    // ─────────────────────────────────────────────────────────────────────────


    if (activeMeds.isEmpty && doseRecords.isEmpty) {
      return IntelligenceSnapshot(
        overallDoseScore: 0.0,
        overallCompletionRate: 0.0,
        overallPunctualityRate: 100.0,
        streakConsistencyRate: 0.0,
        currentStreakDays: 0,
        personalBestStreakDays: 0,
        takenDosesThisWeek: 0,
        totalDosesThisWeek: 0,
        activeMedicinesCount: 0,
        oldestCourseDay: 0,
        consistencyGrade: '--',
        selfComparisonText: 'Add your medication to begin tracking trends.',
        last5DaysAdherence: List.filled(5, 0.0),
        ninetyDayHeatmap: List.filled(90, 0.0),
        medicineAnalytics: const {},
        consistencyInsightNudge: 'Add your medications to unlock daily consistency and routine insights.',
        mindfulIntegrationNudge: 'Add your medications to receive mindful timing and habit integration tips.',
      );
    }

    // 1. Dose-Level Completion Rate (Section 3: Sum doses taken / sum doses scheduled across ALL active meds)
    final completionRate = _calculateCompletionRate(activeMeds, doseRecords, takenSet: takenSet, days: 7, now: now);

    // 2. Punctuality Rate based on category-specific on-time windows (Section 5)
    final punctualityRate = _calculatePunctualityRate(activeMeds, doseRecords, days: 7, now: now);

    // 3. Streak & Streak Consistency (Section 3)
    final currentStreak = _calculateCurrentStreak(activeMeds, takenSet: takenSet, now: now);
    final personalBest = _calculatePersonalBestStreak(activeMeds, takenSet: takenSet, now: now);
    final streakRatio = personalBest > 0 ? (currentStreak / math.max(personalBest, 30)).clamp(0.0, 1.0) : 0.0;

    // 4. Dose Score Formula (Section 3): (0.5 * Completion) + (0.3 * Punctuality) + (0.2 * StreakConsistency * 100)
    final rawDoseScore = (config.completionWeight * completionRate) +
        (config.punctualityWeight * punctualityRate) +
        (config.streakWeight * (streakRatio * 100.0));
    final doseScore = rawDoseScore.clamp(0.0, 100.0);

    // 5. Weekly Stats
    final weeklyStats = _calculateWeeklyDoseCounts(activeMeds, takenSet: takenSet, doseRecords: doseRecords, now: now);

    // 6. Oldest active course day
    int oldestCourseDay = 0;
    if (activeMeds.isNotEmpty) {
      final earliest = activeMeds.map((m) => m.startDate).reduce((a, b) => a.isBefore(b) ? a : b);
      oldestCourseDay = now.difference(earliest).inDays + 1;
    }

    // 7. Consistency Grade (A+, A, B, C, Needs Focus)
    final consistencyGrade = _computeGrade(doseScore);

    // 8. Self-comparison metric (Section 8: This month vs last month)
    final selfComparisonText = _computeSelfComparison(activeMeds, doseRecords, takenSet: takenSet, now: now);

    // 9. Last 5 days adherence
    final last5Days = _computeLast5Days(activeMeds, takenSet: takenSet, now: now);

    // 10. 90-day 3-tier heatmap (Section 7: 1.0=Full 100%, 0.5=Partial >=50%, 0.0=Missed <50%)
    final heatmap = _compute90DayHeatmap(activeMeds, doseRecords, takenSet: takenSet, recordMap: recordMap, now: now);

    // 11. Per-medicine intelligence
    final medMap = <String, MedicineIntelligence>{};
    for (final med in medicines) {
      medMap[med.id] = _computeMedicineIntelligence(med, doseRecords, takenSet: takenSet, now: now);
    }

    // 12. Rule-based Insight Nudges (InsightEngine)
    final insightNudge = InsightEngine.generateConsistencyNudge(
      activeMedsCount: activeMeds.length,
      completionRate: completionRate,
      punctualityRate: punctualityRate,
      currentStreak: currentStreak,
      takenThisWeek: weeklyStats.taken,
      totalThisWeek: weeklyStats.total,
    );

    final mindfulNudge = InsightEngine.generateMindfulIntegrationNudge(
      activeMeds: activeMeds,
      doseRecords: doseRecords,
      punctualityRate: punctualityRate,
    );

    return IntelligenceSnapshot(
      overallDoseScore: doseScore,
      overallCompletionRate: completionRate,
      overallPunctualityRate: punctualityRate,
      streakConsistencyRate: streakRatio,
      currentStreakDays: currentStreak,
      personalBestStreakDays: math.max(currentStreak, personalBest),
      takenDosesThisWeek: weeklyStats.taken,
      totalDosesThisWeek: weeklyStats.total,
      activeMedicinesCount: activeMeds.length,
      oldestCourseDay: oldestCourseDay,
      consistencyGrade: consistencyGrade,
      selfComparisonText: selfComparisonText,
      last5DaysAdherence: last5Days,
      ninetyDayHeatmap: heatmap,
      medicineAnalytics: medMap,
      consistencyInsightNudge: insightNudge,
      mindfulIntegrationNudge: mindfulNudge,
    );
  }

  // --- Calculations ---

  // Helper: build a lookup key matching the takenSet/recordMap format
  static String _slotKey(String medId, DateTime slot) =>
      '$medId|${slot.year}|${slot.month}|${slot.day}|${slot.hour}|${slot.minute}';

  // Helper: pre-parse "HH:mm" schedule strings into (hour, minute) records once
  static List<({int hour, int minute})> _parseTimes(List<String> times) {
    final result = <({int hour, int minute})>[];
    for (final t in times) {
      final parts = t.split(':');
      if (parts.length < 2) continue;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) result.add((hour: h, minute: m));
    }
    return result;
  }

  double _calculateCompletionRate(
    List<Medicine> medicines,
    List<DoseRecord> doseRecords, {
    Set<String>? takenSet,
    required int days,
    required DateTime now,
  }) {
    if (medicines.isEmpty) {
      if (doseRecords.isEmpty) return 0.0;
      final cutoff = now.subtract(Duration(days: days));
      final windowRecs = doseRecords.where((d) => d.scheduledTime.isAfter(cutoff)).toList();
      if (windowRecs.isEmpty) return 0.0;
      final taken = windowRecs.where((d) => d.status == DoseStatus.taken || d.status == DoseStatus.late).length;
      return (taken / windowRecs.length) * 100.0;
    }

    final cutoff = now.subtract(Duration(days: days));
    int totalScheduled = 0;
    int totalTaken = 0;

    for (final med in medicines) {
      final parsedTimes = _parseTimes(med.scheduleTimes); // pre-parse once per med
      final start = med.startDate.isAfter(cutoff) ? med.startDate : cutoff;
      final daysCount = now.difference(start).inDays;

      for (int d = 0; d <= daysCount; d++) {
        final day = DateTime(start.year, start.month, start.day).add(Duration(days: d));
        if (day.isAfter(now)) continue;

        for (final t in parsedTimes) {
          final sched = DateTime(day.year, day.month, day.day, t.hour, t.minute);
          if (sched.isBefore(now)) {
            totalScheduled++;
            // O(1) lookup via pre-built set
            if (takenSet != null
                ? takenSet.contains(_slotKey(med.id, sched))
                : doseRecords.any((r) =>
                    r.medicineId == med.id &&
                    r.scheduledTime.year == sched.year &&
                    r.scheduledTime.month == sched.month &&
                    r.scheduledTime.day == sched.day &&
                    r.scheduledTime.hour == sched.hour &&
                    r.scheduledTime.minute == sched.minute &&
                    (r.status == DoseStatus.taken || r.status == DoseStatus.late))) {
              totalTaken++;
            }
          }
        }
      }
    }

    if (totalScheduled == 0) {
      return totalTaken > 0 ? 100.0 : 0.0;
    }

    return ((totalTaken / totalScheduled) * 100.0).clamp(0.0, 100.0);
  }

  double _calculatePunctualityRate(List<Medicine> medicines, List<DoseRecord> doseRecords, {required int days, required DateTime now}) {
    final cutoff = now.subtract(Duration(days: days));
    final takenRecords = doseRecords.where((d) =>
        (d.status == DoseStatus.taken || d.status == DoseStatus.late) &&
        d.recordedTime.isAfter(cutoff)).toList();

    if (takenRecords.isEmpty) return 100.0;

    int punctualCount = 0;
    final medMap = {for (var m in medicines) m.id: m};

    for (final record in takenRecords) {
      final med = medMap[record.medicineId];
      final windowMinutes = EffectTimingEngine.getOnTimeWindowMinutes(med?.category ?? MedicineCategory.other);

      if (windowMinutes == null) {
        // PRN / As-needed: any taken is on-time
        punctualCount++;
      } else {
        final diffMinutes = record.recordedTime.difference(record.scheduledTime).inMinutes.abs();
        if (diffMinutes <= windowMinutes) {
          punctualCount++;
        }
      }
    }

    return ((punctualCount / takenRecords.length) * 100.0).clamp(0.0, 100.0);
  }

  int _calculateCurrentStreak(
    List<Medicine> medicines, {
    Set<String>? takenSet,
    List<DoseRecord>? doseRecords,
    required DateTime now,
  }) {
    if (medicines.isEmpty && (doseRecords?.isEmpty ?? true)) return 0;
    int streak = 0;

    // Pre-parse each medicine's schedule times once
    final medTimes = {for (final m in medicines) m.id: _parseTimes(m.scheduleTimes)};

    for (int day = 0; day < 90; day++) {
      final d = now.subtract(Duration(days: day));
      final dateOnly = DateTime(d.year, d.month, d.day);

      int dayExpected = 0;
      int dayTaken = 0;

      for (final med in medicines) {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (dateOnly.isBefore(medStart)) continue;

        for (final t in medTimes[med.id]!) {
          final sched = DateTime(d.year, d.month, d.day, t.hour, t.minute);
          if (sched.isBefore(now)) {
            dayExpected++;
            final key = _slotKey(med.id, sched);
            if (takenSet != null
                ? takenSet.contains(key)
                : (doseRecords?.any((r) =>
                    r.medicineId == med.id &&
                    r.scheduledTime.year == sched.year &&
                    r.scheduledTime.month == sched.month &&
                    r.scheduledTime.day == sched.day &&
                    r.scheduledTime.hour == sched.hour &&
                    r.scheduledTime.minute == sched.minute &&
                    (r.status == DoseStatus.taken || r.status == DoseStatus.late)) ?? false)) {
              dayTaken++;
            }
          }
        }
      }

      if (day == 0 && dayExpected == 0) continue;
      if (dayExpected == 0) break;

      if (dayTaken / dayExpected >= 0.70) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  int _calculatePersonalBestStreak(
    List<Medicine> medicines, {
    Set<String>? takenSet,
    List<DoseRecord>? doseRecords,
    required DateTime now,
  }) {
    int best = 0;
    int currentRun = 0;

    // Pre-parse each medicine's schedule times once
    final medTimes = {for (final m in medicines) m.id: _parseTimes(m.scheduleTimes)};

    for (int day = 89; day >= 0; day--) {
      final d = now.subtract(Duration(days: day));
      final dateOnly = DateTime(d.year, d.month, d.day);

      int expected = 0;
      int taken = 0;

      for (final med in medicines) {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (dateOnly.isBefore(medStart)) continue;

        for (final t in medTimes[med.id]!) {
          final sched = DateTime(d.year, d.month, d.day, t.hour, t.minute);
          if (sched.isBefore(now)) {
            expected++;
            final key = _slotKey(med.id, sched);
            if (takenSet != null
                ? takenSet.contains(key)
                : (doseRecords?.any((r) =>
                    r.medicineId == med.id &&
                    r.scheduledTime.year == sched.year &&
                    r.scheduledTime.month == sched.month &&
                    r.scheduledTime.day == sched.day &&
                    r.scheduledTime.hour == sched.hour &&
                    r.scheduledTime.minute == sched.minute &&
                    (r.status == DoseStatus.taken || r.status == DoseStatus.late)) ?? false)) {
              taken++;
            }
          }
        }
      }

      if (expected > 0 && (taken / expected) >= 0.70) {
        currentRun++;
        if (currentRun > best) best = currentRun;
      } else if (expected > 0) {
        currentRun = 0;
      }
    }

    return best;
  }

  ({int taken, int total}) _calculateWeeklyDoseCounts(
    List<Medicine> medicines, {
    required Set<String> takenSet,
    required List<DoseRecord> doseRecords,
    required DateTime now,
  }) {
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    int total = 0;
    int taken = 0;

    for (final med in medicines) {
      final parsedTimes = _parseTimes(med.scheduleTimes);
      final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
      final start = medStart.isAfter(monday) ? medStart : monday;
      final days = now.difference(start).inDays;

      for (int i = 0; i <= days; i++) {
        final d = start.add(Duration(days: i));
        if (d.isAfter(now)) continue;

        for (final t in parsedTimes) {
          final sched = DateTime(d.year, d.month, d.day, t.hour, t.minute);
          if (sched.isBefore(now)) {
            total++;
            if (takenSet.contains(_slotKey(med.id, sched))) taken++;
          }
        }
      }
    }

    return (taken: taken, total: total);
  }

  List<double> _computeLast5Days(
    List<Medicine> medicines, {
    required Set<String> takenSet,
    required DateTime now,
  }) {
    final List<double> result = [];
    // Pre-parse each medicine's schedule times once
    final medTimes = {for (final m in medicines) m.id: _parseTimes(m.scheduleTimes)};

    for (int i = 4; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final dateOnly = DateTime(d.year, d.month, d.day);

      int expected = 0;
      int taken = 0;

      for (final med in medicines) {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (dateOnly.isBefore(medStart)) continue;

        for (final t in medTimes[med.id]!) {
          final sched = DateTime(d.year, d.month, d.day, t.hour, t.minute);
          if (sched.isBefore(now)) {
            expected++;
            if (takenSet.contains(_slotKey(med.id, sched))) taken++;
          }
        }
      }

      result.add(expected == 0 ? 0.0 : (taken / expected).clamp(0.0, 1.0));
    }
    return result;
  }

  List<double> _compute90DayHeatmap(
    List<Medicine> medicines,
    List<DoseRecord> doseRecords, {
    required Set<String> takenSet,
    required Map<String, DoseRecord> recordMap,
    required DateTime now,
  }) {
    final List<double> grid = [];
    // Pre-parse each medicine's schedule times and on-time windows once
    final medTimes = {for (final m in medicines) m.id: _parseTimes(m.scheduleTimes)};
    final medWindows = {for (final m in medicines) m.id: EffectTimingEngine.getOnTimeWindowMinutes(m.category)};

    for (int day = 89; day >= 0; day--) {
      final d = now.subtract(Duration(days: day));
      final dateOnly = DateTime(d.year, d.month, d.day);

      int expected = 0;
      int takenOnTime = 0;
      int takenTotal = 0;

      for (final med in medicines) {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (dateOnly.isBefore(medStart)) continue;

        final window = medWindows[med.id];
        for (final t in medTimes[med.id]!) {
          final sched = DateTime(d.year, d.month, d.day, t.hour, t.minute);
          if (sched.isBefore(now)) {
            expected++;
            final key = _slotKey(med.id, sched);
            if (takenSet.contains(key)) {
              takenTotal++;
              final record = recordMap[key];
              if (record != null) {
                if (window == null) {
                  takenOnTime++;
                } else {
                  final diff = record.recordedTime.difference(record.scheduledTime).inMinutes.abs();
                  if (diff <= window) takenOnTime++;
                }
              } else {
                // record not in map (edge case), count as on-time to avoid false penalty
                takenOnTime++;
              }
            }
          }
        }
      }

      if (expected == 0) {
        grid.add(0.0);
      } else {
        // Section 7 Three-tier rule:
        // Full (1.0): 100% taken on-time
        // Partial (0.5): >= 50% taken
        // Missed (0.0): < 50% taken
        if (takenOnTime == expected) {
          grid.add(1.0);
        } else if ((takenTotal / expected) >= 0.5) {
          grid.add(0.5);
        } else {
          grid.add(0.0);
        }
      }
    }
    return grid;
  }

  MedicineIntelligence _computeMedicineIntelligence(
    Medicine med,
    List<DoseRecord> doseRecords, {
    required Set<String> takenSet,
    required DateTime now,
  }) {
    final adherenceRate = _calculateCompletionRate([med], doseRecords, takenSet: takenSet, days: 30, now: now);
    final punctualityRate = _calculatePunctualityRate([med], doseRecords, days: 30, now: now);
    final streak = _calculateCurrentStreak([med], takenSet: takenSet, now: now);

    final moodAnalysis = EffectTimingEngine.computeMoodImpact(
      category: med.category,
      medicineId: med.id,
      startDate: med.startDate,
      doseRecords: doseRecords,
      now: now,
    );

    final weeklyStrip = _computeWeeklyStrip(med, takenSet: takenSet, now: now);

    final takenCount = doseRecords.where((r) =>
        r.medicineId == med.id &&
        (r.status == DoseStatus.taken || r.status == DoseStatus.late)).length;
    final totalExpected = med.scheduleTimes.length * med.durationDays;
    final progressFraction = '$takenCount/$totalExpected';

    final aiInsight = InsightEngine.generateMedicineInsight(med, adherenceRate, moodAnalysis.label);

    return MedicineIntelligence(
      medicineId: med.id,
      adherenceRate: adherenceRate,
      punctualityRate: punctualityRate,
      currentStreakDays: streak,
      moodImpactLabel: moodAnalysis.label,
      avgFeelingScore: moodAnalysis.avgScore,
      feelingLogCount: moodAnalysis.entryCount,
      weeklyStrip: weeklyStrip,
      progressFraction: progressFraction,
      aiInsight: aiInsight,
    );
  }

  List<bool?> _computeWeeklyStrip(
    Medicine med, {
    required Set<String> takenSet,
    required DateTime now,
  }) {
    final List<bool?> strip = [];
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final parsedTimes = _parseTimes(med.scheduleTimes);

    for (int i = 0; i < 7; i++) {
      final d = monday.add(Duration(days: i));
      if (d.isAfter(now)) {
        strip.add(null);
      } else {
        final medStart = DateTime(med.startDate.year, med.startDate.month, med.startDate.day);
        if (d.isBefore(medStart)) {
          strip.add(null);
          continue;
        }

        int expected = 0;
        int taken = 0;
        for (final t in parsedTimes) {
          final sched = DateTime(d.year, d.month, d.day, t.hour, t.minute);
          if (sched.isBefore(now)) {
            expected++;
            if (takenSet.contains(_slotKey(med.id, sched))) taken++;
          }
        }

        if (expected == 0) {
          strip.add(null);
        } else {
          strip.add(taken >= expected);
        }
      }
    }
    return strip;
  }

  String _computeGrade(double score) {
    if (score >= 95) return 'A+';
    if (score >= 88) return 'A';
    if (score >= 80) return 'B+';
    if (score >= 70) return 'B';
    if (score >= 60) return 'C';
    return 'Needs Focus';
  }

  String _computeSelfComparison(
    List<Medicine> medicines,
    List<DoseRecord> doseRecords, {
    required Set<String> takenSet,
    required DateTime now,
  }) {
    if (medicines.isEmpty) {
      return 'Add medication to establish baseline tracking.';
    }

    final currentMonthRate = _calculateCompletionRate(medicines, doseRecords, takenSet: takenSet, days: 30, now: now);
    final priorMonthEnd = now.subtract(const Duration(days: 30));
    // Note: takenSet is keyed by current-epoch times; prior month uses the full doseRecords for accurate lookups
    final priorMonthRate = _calculateCompletionRate(medicines, doseRecords, days: 30, now: priorMonthEnd);

    if (priorMonthRate == 0) {
      return 'Consistency is ${currentMonthRate.toInt()}% for the past 30 days (Initial Cycle).';
    }

    final diff = (currentMonthRate - priorMonthRate).round();
    if (diff > 0) {
      return '+$diff% vs last month. Adherence trajectory is improving.';
    } else if (diff < 0) {
      return '$diff% vs last month. Take scheduled doses to stabilize coverage.';
    } else {
      return 'Holding stable compared to last month (${currentMonthRate.toInt()}%).';
    }
  }
}

/// Pharmacology-grounded engine for feeling-check cadences and mood impact evaluation (Sections 4 & 5)
class EffectTimingEngine {
  /// Category picklist from Section 4.1
  static List<MedicineCategory> get allCategories => MedicineCategory.values;

  /// Returns the category on-time window in minutes (Section 5)
  /// null indicates As-Needed / PRN (no lateness window)
  static int? getOnTimeWindowMinutes(MedicineCategory category) {
    switch (category) {
      case MedicineCategory.painFever:
      case MedicineCategory.infectionAntibiotic:
        return 60; // ±45-60 min
      case MedicineCategory.bloodPressure:
      case MedicineCategory.cholesterol:
      case MedicineCategory.thyroid:
      case MedicineCategory.diabetes:
        return 180; // ±2-3 hours
      case MedicineCategory.breathingReliever:
        return null; // PRN / As-needed: no lateness concept
      case MedicineCategory.stomachAcid:
        return 60;
      case MedicineCategory.breathingPreventer:
      case MedicineCategory.moodAnxiety:
      case MedicineCategory.allergy:
      case MedicineCategory.vitaminSupplement:
      case MedicineCategory.other:
        return 120;
    }
  }

  /// Whether to prompt for feeling check after a dose (Section 4.3)
  static bool shouldPromptFeelingCheck({
    required MedicineCategory category,
    required DateTime? lastPromptTime,
    required DateTime now,
  }) {
    if (lastPromptTime == null) return true;

    switch (category) {
      case MedicineCategory.painFever:
      case MedicineCategory.stomachAcid:
      case MedicineCategory.breathingReliever:
        return true; // Per-dose immediate check
      case MedicineCategory.infectionAntibiotic:
      case MedicineCategory.diabetes:
      case MedicineCategory.moodAnxiety:
        return now.difference(lastPromptTime).inHours >= 20; // Once daily
      case MedicineCategory.bloodPressure:
      case MedicineCategory.cholesterol:
      case MedicineCategory.breathingPreventer:
      case MedicineCategory.thyroid:
        return now.difference(lastPromptTime).inDays >= 7; // Weekly check
      case MedicineCategory.vitaminSupplement:
        return false; // Off by default
      case MedicineCategory.allergy:
      case MedicineCategory.other:
        return now.difference(lastPromptTime).inDays >= 1;
    }
  }

  /// Section 4.5 integer mapping:
  /// Good = 5, Neutral = 3, Tired = 2, Headache = 2, Dizzy = 1, Nauseous = 1
  static int mapFeelingDescriptorToScore(String feeling) {
    switch (feeling.toLowerCase()) {
      case 'good':
      case 'optimal / great':
      case 'great':
        return 5;
      case 'neutral':
        return 3;
      case 'tired':
      case 'tired / headache':
      case 'headache':
        return 2;
      case 'dizzy':
      case 'nauseous':
      case 'nauseous / dizzy':
      case 'poor':
        return 1;
      default:
        return 3;
    }
  }

  /// Section 4.5 & 4.4: Computes mood impact label and metrics
  static ({
    String label,
    double? avgScore,
    int entryCount,
  }) computeMoodImpact({
    required MedicineCategory category,
    required String medicineId,
    required DateTime startDate,
    required List<DoseRecord> doseRecords,
    required DateTime now,
  }) {
    final windowDays = _getWindowDaysForCategory(category);
    final minEntries = _getMinEntriesForCategory(category);

    final cutoff = now.subtract(Duration(days: windowDays));
    final recordsInWindow = doseRecords
        .where((r) => r.medicineId == medicineId && r.feelingScore != null && r.recordedTime.isAfter(cutoff))
        .toList()
      ..sort((a, b) => a.recordedTime.compareTo(b.recordedTime));

    final totalEntries = recordsInWindow.length;

    // Mood/Anxiety safeguard: 14 days minimum before showing any trend label
    if (category == MedicineCategory.moodAnxiety) {
      final daysSinceStart = now.difference(startDate).inDays;
      if (daysSinceStart < 14 || totalEntries < minEntries) {
        return (label: 'Building baseline', avgScore: null, entryCount: totalEntries);
      }
    }

    if (totalEntries < minEntries) {
      return (label: 'Building baseline', avgScore: null, entryCount: totalEntries);
    }

    final scores = recordsInWindow.map((r) => r.feelingScore!.toDouble()).toList();
    final overallAvg = scores.reduce((a, b) => a + b) / scores.length;

    final half = (scores.length / 2).floor();
    final firstHalf = scores.sublist(0, half);
    final secondHalf = scores.sublist(half);

    final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
    final secondAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;
    final diff = secondAvg - firstAvg;

    String label;
    if (diff > 0.5) {
      label = 'Improving';
    } else if (diff < -0.5) {
      label = 'Variable';
    } else {
      label = 'Stable';
    }

    return (label: label, avgScore: overallAvg, entryCount: totalEntries);
  }

  static int _getWindowDaysForCategory(MedicineCategory category) {
    switch (category) {
      case MedicineCategory.painFever:
      case MedicineCategory.stomachAcid:
      case MedicineCategory.breathingReliever:
        return 7;
      case MedicineCategory.infectionAntibiotic:
        return 5;
      case MedicineCategory.diabetes:
      case MedicineCategory.moodAnxiety:
        return 14;
      case MedicineCategory.bloodPressure:
      case MedicineCategory.cholesterol:
      case MedicineCategory.breathingPreventer:
        return 21;
      case MedicineCategory.thyroid:
        return 28;
      default:
        return 14;
    }
  }

  static int _getMinEntriesForCategory(MedicineCategory category) {
    switch (category) {
      case MedicineCategory.painFever:
      case MedicineCategory.stomachAcid:
      case MedicineCategory.breathingReliever:
        return 3;
      case MedicineCategory.infectionAntibiotic:
        return 3;
      case MedicineCategory.moodAnxiety:
      case MedicineCategory.diabetes:
        return 7;
      case MedicineCategory.thyroid:
        return 4;
      default:
        return 3;
    }
  }

  /// Auto-suggest medicine category from local generic & brand name database (Section 4.1)
  static MedicineCategory suggestCategory(String medicineName) {
    final query = medicineName.trim().toLowerCase();
    if (query.isEmpty) return MedicineCategory.other;

    if (_matches(query, [
      'paracetamol', 'crocin', 'dolo', 'calpol', 'ibuprofen', 'combiflam',
      'aspirin', 'disprin', 'tramadol', 'diclofenac', 'voveran', 'naproxen'
    ])) {
      return MedicineCategory.painFever;
    }

    if (_matches(query, [
      'amoxicillin', 'augmentin', 'mox', 'azithromycin', 'azithral', 'zithromax',
      'ciprofloxacin', 'ciplox', 'ofloxacin', 'cefixime', 'taxim', 'doxycycline'
    ])) {
      return MedicineCategory.infectionAntibiotic;
    }

    if (_matches(query, [
      'amlodipine', 'amlong', 'stamlo', 'telmisartan', 'telma', 'micardis',
      'losartan', 'atenolol', 'metoprolol', 'betaloc', 'enalapril', 'ramipril'
    ])) {
      return MedicineCategory.bloodPressure;
    }

    if (_matches(query, [
      'metformin', 'glycomet', 'glucophage', 'glimepiride', 'amaryl',
      'vildagliptin', 'galvus', 'sitagliptin', 'januvia', 'dapagliflozin', 'forxiga'
    ])) {
      return MedicineCategory.diabetes;
    }

    if (_matches(query, [
      'thyronorm', 'eltroxin', 'levothyroxine', 'synthroid', 'thyroxine'
    ])) {
      return MedicineCategory.thyroid;
    }

    if (_matches(query, [
      'atorvastatin', 'atorva', 'lipitor', 'rosuvastatin', 'rosuvas', 'crestor', 'simvastatin'
    ])) {
      return MedicineCategory.cholesterol;
    }

    if (_matches(query, [
      'pantoprazole', 'pan', 'pantocid', 'omeprazole', 'omez', 'rabeprazole',
      'rabekind', 'esomeprazole', 'nexpro', 'antacid', 'gelusil', 'digene'
    ])) {
      return MedicineCategory.stomachAcid;
    }

    if (_matches(query, [
      'salbutamol', 'asthalin', 'ventolin', 'levolin', 'budecort', 'budesonide',
      'seroflo', 'foracort', 'inhaler', 'rotahaler'
    ])) {
      return MedicineCategory.breathingReliever;
    }

    if (_matches(query, [
      'sertraline', 'zoloft', 'escitalopram', 'nexito', 'cipralex', 'fluoxetine',
      'prozac', 'duloxetine', 'clonazepam', 'clona', 'alprazolam', 'alprax'
    ])) {
      return MedicineCategory.moodAnxiety;
    }

    if (_matches(query, [
      'cetirizine', 'cetzine', 'okacet', 'levocetirizine', 'allegra', 'fexofenadine',
      'loratadine', 'montelukast', 'montair'
    ])) {
      return MedicineCategory.allergy;
    }

    if (_matches(query, [
      'vitamin', 'calcium', 'shelcal', 'becosules', 'zincovit', 'folic acid',
      'omega 3', 'fish oil', 'iron', 'neurobion', 'evion'
    ])) {
      return MedicineCategory.vitaminSupplement;
    }

    return MedicineCategory.other;
  }

  static bool _matches(String name, List<String> keywords) {
    return keywords.any((k) => name.contains(k));
  }
}

/// Rule-based insight generation (Section 2 InsightEngine - no external ML)
class InsightEngine {
  static String generateConsistencyNudge({
    required int activeMedsCount,
    required double completionRate,
    required double punctualityRate,
    required int currentStreak,
    required int takenThisWeek,
    required int totalThisWeek,
  }) {
    if (activeMedsCount == 0) {
      return 'Add your medications to unlock daily consistency and routine insights.';
    }

    if (completionRate >= 90 && punctualityRate >= 85) {
      return 'Excellent routine. Your doses are logged within recommended time windows, protecting steady coverage.';
    } else if (completionRate >= 80) {
      return 'Solid foundation. Taking doses closer to your scheduled time will boost medication effectiveness.';
    } else if (completionRate >= 50) {
      return 'Routine building. Aim to take scheduled morning doses consistently with breakfast for best absorption.';
    } else {
      return 'Adherence is below prescribed targets. Consider reviewing your daily schedule with your doctor.';
    }
  }

  static String generateMindfulIntegrationNudge({
    required List<Medicine> activeMeds,
    required List<DoseRecord> doseRecords,
    required double punctualityRate,
  }) {
    if (activeMeds.isEmpty) {
      return 'Add your medications to receive mindful timing and habit integration tips.';
    }

    final hasBreakfastMed = activeMeds.any((m) =>
        m.specialInstructions.toLowerCase().contains('breakfast') ||
        m.specialInstructions.toLowerCase().contains('food') ||
        m.specialInstructions.toLowerCase().contains('meal'));

    if (hasBreakfastMed) {
      return 'Taking your medication with breakfast stabilizes absorption and reduces stomach discomfort.';
    }

    if (punctualityRate >= 85) {
      return 'Taking your doses on time maintains steady medication levels in your body throughout the day.';
    }

    return 'Pair your medicine schedule with daily cues (morning tea, brushing teeth) to automate your routine.';
  }

  static String generateMedicineInsight(Medicine med, double adherence, String moodLabel) {
    if (adherence >= 85) {
      return 'Optimal course compliance. Steady therapeutic levels maintained.';
    } else if (adherence >= 60) {
      return 'Consistency building. Maintain regular daily intervals for optimal absorption.';
    } else {
      return 'Doses are frequently delayed or missed. Re-align schedule times with daily habits.';
    }
  }
}
