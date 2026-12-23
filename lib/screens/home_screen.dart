import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../services/storage_service.dart';
import '../models/models.dart';
import '../widgets/adherence_ring.dart';
import '../widgets/medicine_visual_widget.dart';
import '../widgets/dose_detail_modal.dart';
import '../widgets/glass_panel.dart';
import '../core/time_utils.dart';
import 'dose_score_detail_screen.dart';
import 'settings_screen.dart';
import 'add_medicine_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onNavigateToChecklist;

  const HomeScreen({
    super.key,
    required this.onNavigateToChecklist,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final List<Animation<double>> _fadeAnims;
  late final List<Animation<Offset>> _slideAnims;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnims = List.generate(4, (i) {
      return CurvedAnimation(
        parent: _animController,
        curve: Interval(i * 0.15, 0.4 + i * 0.15, curve: Curves.easeOut),
      );
    });

    _slideAnims = List.generate(4, (i) {
      return Tween<Offset>(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: _animController,
        curve: Interval(i * 0.15, 0.4 + i * 0.15, curve: Curves.easeOut),
      ));
    });

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();
    final now = DateTime.now();
    final snapshot = storage.intelligence;
    final adherenceScore = snapshot.overallDoseScore;
    final activeMeds = storage.activeMedicines;

    // 1. Pre-index today's dose records into an O(1) lookup Map
    final todayRecordsMap = <String, DoseRecord>{};
    for (final r in storage.doseRecords) {
      if (r.scheduledTime.year == now.year &&
          r.scheduledTime.month == now.month &&
          r.scheduledTime.day == now.day) {
        final key = '${r.medicineId}_${r.scheduledTime.hour}_${r.scheduledTime.minute}';
        todayRecordsMap[key] = r;
      }
    }

    // 2. Build today's dose schedule and filter for upcoming doses only
    final List<_HomeUpcomingDoseItem> upcomingDoses = [];
    for (final med in activeMeds) {
      for (final timeStr in med.scheduleTimes) {
        final tod = TimeUtils.parseToTimeOfDay(timeStr);
        final scheduledDateTime =
            DateTime(now.year, now.month, now.day, tod.hour, tod.minute);

        final key = '${med.id}_${tod.hour}_${tod.minute}';
        final matchedRecord = todayRecordsMap[key];

        final isLogged = matchedRecord != null &&
            (matchedRecord.status == DoseStatus.taken ||
                matchedRecord.status == DoseStatus.late);

        // Show only upcoming (future unlogged) doses
        if (!isLogged && scheduledDateTime.isAfter(now)) {
          upcomingDoses.add(
            _HomeUpcomingDoseItem(
              medicine: med,
              timeStr: timeStr,
              scheduledTime: scheduledDateTime,
            ),
          );
        }
      }
    }
    upcomingDoses.sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DAILY OVERVIEW',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: context.welmedPrimary,
              ),
            ),
            Text(
              _greeting,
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
          Semantics(
            label: 'Today is ${DateFormat('EEEE, MMMM d').format(now)}',
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: context.welmedBadgeBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: context.isDark ? Colors.white24 : Colors.white,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipOval(
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 18,
                      height: 18,
                      cacheWidth: 54,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('MMM d').format(now).toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: context.welmedTextPrimary,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings & Menu',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: storage,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. DOSE SCORE CARD (Glassmorphic)
                SlideTransition(
                  position: _slideAnims[0],
                  child: FadeTransition(
                    opacity: _fadeAnims[0],
                    child: GlassPanel(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'WEEKLY DOSE SCORE',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.4,
                                        color: context.welmedTextMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${adherenceScore.toInt()}% Adherence',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        color: context.welmedTextPrimary,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (activeMeds.isEmpty)
                                      Container(
                                        margin: const EdgeInsets.only(top: 2),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3.5),
                                        decoration: BoxDecoration(
                                          color: context.welmedPrimary
                                              .withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                              color: context.welmedPrimary
                                                  .withValues(alpha: 0.25)),
                                        ),
                                        child: Text(
                                          'Add medications to begin tracking compliance',
                                          style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.bold,
                                              color: context.welmedPrimary),
                                        ),
                                      )
                                    else
                                      Text(
                                        adherenceScore >= 80
                                            ? 'Optimal therapeutic range'
                                            : 'Action needed on morning doses',
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            color: context.welmedTextSecondary),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              AdherenceRing(
                                score: adherenceScore,
                                size: 82,
                                strokeWidth: 9,
                                showLabel: false,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          // Last 5 Days Consistency Bar
                          Row(
                            children: [
                              Text('Last 5 Days:',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: context.welmedTextMuted)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Row(
                                  children:
                                      snapshot.last5DaysAdherence.map((score) {
                                    final hasActivity = score > 0;
                                    final isCompliant = score >= 0.70;
                                    return Expanded(
                                      child: Container(
                                        height: 5,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 2.5),
                                        decoration: BoxDecoration(
                                          color: hasActivity
                                              ? (isCompliant
                                                  ? WelMedTheme.statusTaken
                                                  : WelMedTheme.statusLate)
                                              : context.welmedBorder,
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 24, color: context.welmedBorder),
                          InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) =>
                                        const DoseScoreDetailScreen()),
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'View breakdown & rank',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: context.welmedPrimary),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Details',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: context.welmedPrimary),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(Icons.arrow_forward_ios,
                                          size: 12,
                                          color: context.welmedPrimary),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. CONSISTENCY INSIGHT CARD
                SlideTransition(
                  position: _slideAnims[1],
                  child: FadeTransition(
                    opacity: _fadeAnims[1],
                    child: activeMeds.isEmpty
                        ? GlassPanel(
                            backgroundColor:
                                context.welmedPrimary.withValues(alpha: 0.08),
                            border: Border.all(
                                color: context.welmedPrimary
                                    .withValues(alpha: 0.22),
                                width: 1.2),
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: context.welmedPrimary
                                        .withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.lock_outline,
                                      size: 20, color: context.welmedPrimary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Consistency Insight',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: context.welmedPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Insights will activate as you log your daily doses',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: context.welmedTextPrimary,
                                            height: 1.35),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : GlassPanel(
                            backgroundColor:
                                context.welmedSecondary.withValues(alpha: 0.10),
                            border: Border.all(
                                color: context.welmedSecondary
                                    .withValues(alpha: 0.25),
                                width: 1.2),
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: context.welmedSecondary
                                        .withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.insights,
                                      size: 20, color: context.welmedSecondary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Consistency Insight',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: context.welmedSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        snapshot.consistencyInsightNudge,
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            color: context.welmedTextPrimary,
                                            height: 1.35),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2.5 DOCTOR'S ADVICE REGISTRY CARD (if recorded)
                if (storage.patient.medicalAdvice.trim().isNotEmpty) ...[
                  SlideTransition(
                    position: _slideAnims[2],
                    child: FadeTransition(
                      opacity: _fadeAnims[2],
                      child: GlassPanel(
                        backgroundColor:
                            WelMedTheme.sageGreen.withValues(alpha: 0.08),
                        border: Border.all(
                            color:
                                WelMedTheme.sageGreen.withValues(alpha: 0.28),
                            width: 1.2),
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: WelMedTheme.sageGreen
                                    .withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.medical_services_outlined,
                                  size: 20, color: WelMedTheme.sageGreen),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          "DOCTOR'S ADVICE",
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.2,
                                            color: context.isDark ? WelMedTheme.darkSageGreen : WelMedTheme.sageGreen,
                                          ),
                                        ),
                                      ),
                                      if (storage.patient.doctorName
                                          .trim()
                                          .isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            storage.patient.doctorName
                                                    .startsWith('Dr.')
                                                ? storage.patient.doctorName
                                                : 'Dr. ${storage.patient.doctorName}',
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: context.welmedTextMuted),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    storage.patient.medicalAdvice,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: context.welmedTextPrimary,
                                        height: 1.4),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 3. SCHEDULE STREAK CARD
                SlideTransition(
                  position: _slideAnims[2],
                  child: FadeTransition(
                    opacity: _fadeAnims[2],
                    child: GlassPanel(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: context.welmedPrimary
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.local_fire_department,
                                      color: context.welmedPrimary, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${storage.currentStreakDays} Day Streak',
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: context.welmedTextPrimary),
                                      ),
                                      Text(
                                        storage.currentStreakDays > 0
                                            ? 'Consecutive compliance'
                                            : 'Start your streak today',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: context.welmedTextMuted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: context.welmedBadgeBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.welmedBorder),
                            ),
                            child: Text(
                              storage.currentStreakDays > 0
                                  ? 'Top 12%'
                                  : 'Ready',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: context.welmedTextPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // 4. UPCOMING MEDICATIONS LIST
                SlideTransition(
                  position: _slideAnims[3],
                  child: FadeTransition(
                    opacity: _fadeAnims[3],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'UPCOMING TODAY',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: context.welmedTextSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: widget.onNavigateToChecklist,
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 8),
                                child: Text(
                                  'View Timeline →',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: context.welmedPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        if (activeMeds.isEmpty)
                          GlassPanel(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Icon(Icons.add_circle_outline,
                                    size: 40, color: context.welmedPrimary),
                                const SizedBox(height: 10),
                                Text(
                                  'No Medications Added Yet',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: context.welmedTextPrimary),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Add your prescriptions or daily supplements to start tracking adherence and receiving reminders.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      color: context.welmedTextSecondary),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const AddMedicineScreen()),
                                  ),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Add Medication'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: context.welmedPrimary,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (upcomingDoses.isEmpty)
                          GlassPanel(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: WelMedTheme.statusTaken
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check_circle_outline,
                                      color: WelMedTheme.statusTaken, size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'All Caught Up for Today',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: context.welmedTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'No remaining upcoming doses scheduled for today.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.welmedTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...upcomingDoses.take(3).map((item) {
                            final med = item.medicine;
                            return GlassPanel(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  MedicineVisualWidget(
                                      type: med.formVisual, size: 44),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          med.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: context.welmedTextPrimary),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${med.fullDose} • ${med.specialInstructions}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: context.welmedTextMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: WelMedTheme.primaryMaroon
                                              .withValues(alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          TimeUtils.formatTimeString(item.timeStr),
                                          style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: WelMedTheme.primaryMaroon),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      InkWell(
                                        onTap: () {
                                          showDialog(
                                            context: context,
                                            builder: (_) => DoseDetailModal(
                                              medicine: med,
                                              scheduledTime: item.scheduledTime,
                                            ),
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(8),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                              vertical: 8, horizontal: 12),
                                          child: Text(
                                            'Log now',
                                            style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: WelMedTheme.statusTaken),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                        const SizedBox(height: 12),

                        // 5. MINDFUL INTEGRATION CARD (Terracotta Glass)
                        if (activeMeds.isEmpty)
                          GlassPanel(
                            backgroundColor:
                                WelMedTheme.terracotta.withValues(alpha: 0.08),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: WelMedTheme.terracotta
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.self_improvement,
                                      color: context.welmedPrimary,
                                      size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Mindful Integration',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: context.welmedTextPrimary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Track doses consistently to unlock mindful timing suggestions',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: context.welmedTextSecondary,
                                            height: 1.35),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          GlassPanel(
                            backgroundColor:
                                const Color(0xFF922B20).withValues(alpha: 0.08),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF922B20)
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.self_improvement,
                                      color: context.welmedPrimary,
                                      size: 24),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Mindful Integration',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: context.welmedTextPrimary),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        snapshot.mindfulIntegrationNudge,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: context.welmedTextSecondary,
                                            height: 1.35),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: WelMedTheme.border.withValues(alpha: 0.6),
                          ),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/logo.png',
                            cacheWidth: 80,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'WelMed Health',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: context.welmedTextMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 90), // Space for floating bottom nav
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HomeUpcomingDoseItem {
  final Medicine medicine;
  final String timeStr;
  final DateTime scheduledTime;

  _HomeUpcomingDoseItem({
    required this.medicine,
    required this.timeStr,
    required this.scheduledTime,
  });
}
