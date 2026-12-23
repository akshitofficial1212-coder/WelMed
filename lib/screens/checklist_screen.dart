import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/time_utils.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../widgets/medicine_visual_widget.dart';
import '../widgets/dose_detail_modal.dart';
import '../widgets/unscheduled_dose_modal.dart';
import '../widgets/glass_panel.dart';
import '../widgets/google_review_popup.dart';
import 'add_medicine_screen.dart';
import 'settings_screen.dart';

class _ChecklistDoseItem {
  final Medicine medicine;
  final String timeStr;
  final DateTime scheduledTime;
  final bool isLogged;
  final DoseRecord? record;

  _ChecklistDoseItem({
    required this.medicine,
    required this.timeStr,
    required this.scheduledTime,
    required this.isLogged,
    this.record,
  });

  bool get isLate => !isLogged && scheduledTime.isBefore(DateTime.now());
  bool get isUpcoming => !isLogged && scheduledTime.isAfter(DateTime.now());

  String get lateDurationText {
    final diff = DateTime.now().difference(scheduledTime);
    if (diff.inHours >= 1) {
      return '${diff.inHours}h late';
    } else {
      return '${diff.inMinutes.clamp(1, 59)}m late';
    }
  }

  String get formattedScheduledTime {
    return TimeUtils.formatDateTime(scheduledTime);
  }
}

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  @override
  void initState() {
    super.initState();
    // Run 24-hour auto-skip evaluation for any doses unlogged for >= 24 hours
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StorageService().autoSkipUnloggedDosesAfter24Hours();
    });
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();

    return ListenableBuilder(
      listenable: storage,
      builder: (context, _) {
        final medicines = storage.activeMedicines;
        final archivedMeds =
            storage.medicines.where((m) => m.isArchived).toList();
        final now = DateTime.now();

        // 1. Pre-index today's dose records into an O(1) lookup Map
        // Eliminates O(M x N) nested scans over all historical records on every frame
        final todayRecordsMap = <String, DoseRecord>{};
        for (final r in storage.doseRecords) {
          if (r.scheduledTime.year == now.year &&
              r.scheduledTime.month == now.month &&
              r.scheduledTime.day == now.day) {
            final key = '${r.medicineId}_${r.scheduledTime.hour}_${r.scheduledTime.minute}';
            todayRecordsMap[key] = r;
          }
        }

        // 2. Build all expected scheduled doses for today
        final List<_ChecklistDoseItem> allDosesToday = [];

        for (final med in medicines) {
          for (final timeStr in med.scheduleTimes) {
            final tod = TimeUtils.parseToTimeOfDay(timeStr);
            final scheduledDateTime =
                DateTime(now.year, now.month, now.day, tod.hour, tod.minute);

            final key = '${med.id}_${tod.hour}_${tod.minute}';
            final matchedRecord = todayRecordsMap[key];

            final isLogged = matchedRecord != null &&
                (matchedRecord.status == DoseStatus.taken ||
                    matchedRecord.status == DoseStatus.late);

            allDosesToday.add(
              _ChecklistDoseItem(
                medicine: med,
                timeStr: timeStr,
                scheduledTime: scheduledDateTime,
                isLogged: isLogged,
                record: matchedRecord,
              ),
            );
          }
        }

        // Sort by scheduled time
        allDosesToday
            .sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));

        final lateDoses = allDosesToday.where((d) => d.isLate).toList();
        final upcomingDoses = allDosesToday.where((d) => d.isUpcoming).toList();
        final incompleteDoses =
            allDosesToday.where((d) => !d.isLogged).toList();
        final completedDoses = allDosesToday.where((d) => d.isLogged).toList();

        // Retrieve missed or skipped doses from today and past 48 hours (including auto-skipped)
        final missedAndSkippedRecords =
            storage.getRecentMissedAndSkippedDoses();

        // Determine next dose label
        String nextDoseLabel = 'NO DOSES';
        if (upcomingDoses.isNotEmpty) {
          nextDoseLabel = 'NEXT: ${upcomingDoses.first.formattedScheduledTime}';
        } else if (lateDoses.isNotEmpty) {
          nextDoseLabel = '${lateDoses.length} OVERDUE';
        } else if (medicines.isNotEmpty && completedDoses.isNotEmpty) {
          nextDoseLabel = 'ALL ON TRACK';
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DAILY SCHEDULE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: context.welmedPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'My Checklist',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: context.welmedTextPrimary,
                    letterSpacing: -0.8,
                  ),
                ),
              ],
            ),
            actions: [
              // Next Dose Countdown Pill
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: lateDoses.isNotEmpty
                      ? WelMedTheme.statusLate
                      : WelMedTheme.primaryMaroon,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: (lateDoses.isNotEmpty
                              ? WelMedTheme.statusLate
                              : WelMedTheme.primaryMaroon)
                          .withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                        lateDoses.isNotEmpty
                            ? Icons.warning_amber_rounded
                            : Icons.schedule,
                        color: Colors.white,
                        size: 14),
                    const SizedBox(width: 6),
                    Text(
                      nextDoseLabel,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Settings & Menu',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Empty state if no medicines entered
                if (medicines.isEmpty) ...[
                  GlassPanel(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: WelMedTheme.primaryMaroon
                                .withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.medication_outlined,
                              size: 48, color: WelMedTheme.primaryMaroon),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Active Medications',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: context.welmedTextPrimary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your prescription or supplement to establish your daily intake schedule and clinical alarms.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13,
                              color: context.welmedTextSecondary,
                              height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const AddMedicineScreen()),
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Your First Medicine'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.welmedPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // 1. Attention Required Alert Banner (if overdue)
                if (lateDoses.isNotEmpty) ...[
                  Semantics(
                    label:
                        '${lateDoses.length} overdue doses needing immediate attention',
                    liveRegion: true,
                    child: Column(
                      children: [
                        GlassPanel(
                          backgroundColor:
                              const Color(0xFFFEF2F2).withValues(alpha: 0.65),
                          border: Border.all(
                              color: const Color(0xFFFECACA), width: 1.2),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: WelMedTheme.statusLate
                                      .withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.warning_amber_rounded,
                                    color: WelMedTheme.statusLate, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'You have ${lateDoses.length} ${lateDoses.length == 1 ? "dose" : "doses"} needing immediate review',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF991B1B)),
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios,
                                  size: 12, color: Color(0xFF991B1B)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ],

                // 2. INCOMPLETE & UPCOMING TODAY SECTION
                if (incompleteDoses.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                'UPCOMING TODAY',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: context.welmedPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: WelMedTheme.primaryMaroon
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${incompleteDoses.length} PENDING',
                                style: TextStyle(
                                  color: context.welmedPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${completedDoses.length}/${allDosesToday.length} Done',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: context.welmedTextMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...incompleteDoses.map((item) {
                    final isOverdue = item.isLate;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassPanel(
                        border: Border.all(
                          color: isOverdue
                              ? const Color(0xFFFCA5A5)
                              : WelMedTheme.border,
                          width: isOverdue ? 1.4 : 1.0,
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            MedicineVisualWidget(
                                type: item.medicine.formVisual, size: 44),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.medicine.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 3),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isOverdue
                                          ? WelMedTheme.statusLate
                                              .withValues(alpha: 0.12)
                                          : WelMedTheme.tertiaryTeal
                                              .withValues(alpha: 0.12),
                                      borderRadius:
                                          BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      isOverdue ? 'LATE' : 'UPCOMING',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: isOverdue
                                            ? WelMedTheme.statusLate
                                            : WelMedTheme.tertiaryTeal,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.medicine.fullDose} • Scheduled ${item.formattedScheduledTime}',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: context.welmedTextMuted),
                                  ),
                                  if (isOverdue) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      item.lateDurationText,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: WelMedTheme.statusLate,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: () async { final result = await showDialog<bool>( context: context, builder: (_) => DoseDetailModal(
                                    medicine: item.medicine,
                                    scheduledTime: item.scheduledTime,
                                    initialStatus: isOverdue
                                        ? DoseStatus.late
                                        : DoseStatus.taken, ), ); if (result == true && context.mounted) { GoogleReviewPopup.checkAndShow(context, storage); } },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isOverdue
                                    ? WelMedTheme.statusLate
                                    : WelMedTheme.primaryMaroon,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                minimumSize: const Size(0, 44),
                              ),
                              child: Text(
                                isOverdue ? 'Log Late' : 'Log Taken',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                ],

                // 3. COMPLETED DOSES TODAY
                if (completedDoses.isNotEmpty) ...[
                  Row(
                    children: [
                      const Flexible(
                        child: Text(
                          'COMPLETED TODAY',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: WelMedTheme.statusTaken,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color:
                              WelMedTheme.statusTaken.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${completedDoses.length} LOGGED',
                          style: const TextStyle(
                            color: WelMedTheme.statusTaken,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...completedDoses.map((item) {
                    final recordedTimeStr = item.record != null
                        ? TimeUtils.formatDateTime(item.record!.recordedTime)
                        : item.formattedScheduledTime;

                    return GlassPanel(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          MedicineVisualWidget(
                              type: item.medicine.formVisual, size: 40),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.medicine.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.medicine.fullDose} • Recorded at $recordedTimeStr',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: context.welmedTextMuted),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: WelMedTheme.statusTaken
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check,
                                    size: 14, color: WelMedTheme.statusTaken),
                                SizedBox(width: 4),
                                Text(
                                  'TAKEN',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: WelMedTheme.statusTaken,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                ],

                // 4. DEDICATED SPACE FOR MISSED OR SKIPPED DOSES
                // Doses unlogged for 24h are auto-marked skipped, plus user-skipped doses
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              'MISSED & SKIPPED DOSES',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: context.welmedTextSecondary,
                              ),
                            ),
                          ),
                          if (missedAndSkippedRecords.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: WelMedTheme.statusSkipped
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${missedAndSkippedRecords.length} RECORDED',
                                style: const TextStyle(
                                  color: WelMedTheme.statusSkipped,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Last 48 Hours',
                      style:
                          TextStyle(fontSize: 11, color: context.welmedTextMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (missedAndSkippedRecords.isEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: context.welmedBadgeBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: WelMedTheme.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline,
                            color: WelMedTheme.statusTaken, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'No missed or skipped doses in the past 48 hours. Excellent consistency!',
                            style: TextStyle(
                                fontSize: 12, color: context.welmedTextSecondary),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  ...missedAndSkippedRecords.map((record) {
                    final med = storage.medicines
                        .where((m) => m.id == record.medicineId)
                        .firstOrNull;
                    final medName = med?.name ?? 'Medication';
                    final medDose = med?.fullDose ?? '';
                    final formVisual =
                        med?.formVisual ?? FormFactorType.tabletRegular;
                    final timeStr =
                        TimeUtils.formatDateTime(record.scheduledTime);
                    final isAutoSkipped =
                        record.clinicalNotes.contains('Auto-marked skipped') ||
                            record.clinicalNotes.contains('24+ hours');

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassPanel(
                        backgroundColor: context.welmedBadgeBg,
                        border: Border.all(
                          color:
                              WelMedTheme.statusSkipped.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            MedicineVisualWidget(type: formVisual, size: 38),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          medName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      if (medDose.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          '($medDose)',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: context.welmedTextMuted),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Scheduled for $timeStr',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: context.welmedTextMuted),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isAutoSkipped
                                        ? 'Auto-skipped: unlogged for 24+ hours'
                                        : (record.clinicalNotes.isNotEmpty
                                            ? record.clinicalNotes
                                            : 'Skipped dose'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isAutoSkipped
                                          ? WelMedTheme.statusLate
                                          : WelMedTheme.statusSkipped,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: WelMedTheme.statusSkipped
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                record.status == DoseStatus.missed
                                    ? 'MISSED'
                                    : 'SKIPPED',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: WelMedTheme.statusSkipped,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                ],

                // 5. ARCHIVED COURSES
                if (archivedMeds.isNotEmpty) ...[
                  Text(
                    'ARCHIVED COURSES',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: context.welmedTextMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...archivedMeds.map((med) {
                    return GlassPanel(
                      margin: const EdgeInsets.only(bottom: 10),
                      backgroundColor: context.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.45),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.isDark ? Colors.white12 : Colors.grey.shade300,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.history,
                                color: WelMedTheme.statusArchived, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${med.name} (${med.fullDose})',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: context.welmedTextPrimary),
                                ),
                                Text(
                                  'Completed • Saved for doctor report',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: context.welmedTextMuted),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: context.isDark ? Colors.white12 : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'ARCHIVED',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: WelMedTheme.statusArchived),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                ],

                // 6. "+ LOG UNSCHEDULED DOSE" Button
                GlassPanel(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => const UnscheduledDoseModal(),
                    );
                  },
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  border: Border.all(
                    color: context.welmedPrimary.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add,
                          color: context.welmedPrimary, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '+ LOG AS-NEEDED DOSE',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                            color: context.welmedPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 90), // Space for floating bottom nav
              ],
            ),
          ),
        );
      },
    );
  }
}


