import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/storage_service.dart';
import '../services/pdf_service.dart';
import '../widgets/adherence_ring.dart';
import '../widgets/sanctuary_background.dart';
import '../widgets/glass_panel.dart';
import '../core/time_utils.dart';

class DoseScoreDetailScreen extends StatelessWidget {
  const DoseScoreDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();
    final snapshot = storage.intelligence;
    final adherenceScore = snapshot.overallDoseScore;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Dose Score Analysis'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export Report',
            onPressed: () => PdfExportService.exportAndPrint(storage),
          ),
        ],
      ),
      body: SanctuaryBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Hero Score Card
                    GlassPanel(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          AdherenceRing(
                            score: adherenceScore,
                            size: 130,
                            strokeWidth: 12,
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: WelMedTheme.terracotta
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: WelMedTheme.terracotta
                                      .withValues(alpha: 0.25)),
                            ),
                            child: Text(
                              snapshot.selfComparisonText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: WelMedTheme.terracotta,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Weighted Score: 50% Completion (${snapshot.overallCompletionRate.toInt()}%), 30% Punctuality (${snapshot.overallPunctualityRate.toInt()}%), 20% Streak consistency.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 13,
                                color: context.welmedTextSecondary,
                                height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Stat Tiles
                    Row(
                      children: [
                        _buildStatTile(context, 
                          'Weekly Doses',
                          '${snapshot.takenDosesThisWeek}/${snapshot.totalDosesThisWeek}',
                          Icons.check_circle_outline,
                          WelMedTheme.statusTaken,
                        ),
                        const SizedBox(width: 8),
                        _buildStatTile(context, 
                          'Avg. Punctual',
                          '${snapshot.overallPunctualityRate.toInt()}%',
                          Icons.schedule,
                          WelMedTheme.sanctuaryTeal,
                        ),
                        const SizedBox(width: 8),
                        _buildStatTile(context, 
                          'Course Day',
                          'Day ${snapshot.oldestCourseDay}',
                          Icons.calendar_month,
                          WelMedTheme.terracotta,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Understanding Your Score Card
                    GlassPanel(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Understanding your Score',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: context.welmedTextPrimary),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'The Dose Score is a weighted average of your intake punctuality, missed doses, and consistency. A score above 75% indicates strong adherence.',
                            style: TextStyle(
                                fontSize: 13,
                                color: context.welmedTextSecondary,
                                height: 1.4),
                          ),
                          const SizedBox(height: 14),
                          TextButton.icon(
                            onPressed: () =>
                                PdfExportService.exportAndPrint(storage),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text(
                              'DOWNLOAD FULL REPORT',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: WelMedTheme.terracotta,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Adherence Logs per Medicine
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'ADHERENCE LOGS',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                              color: context.welmedTextSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: context.welmedBadgeBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.7)),
                          ),
                          child: Text('Last 7 Days',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600, color: context.welmedTextPrimary)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (storage.activeMedicines.isEmpty)
                      GlassPanel(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: Text(
                            'No active medications to display adherence logs.',
                            style: TextStyle(
                              fontSize: 13,
                              color: context.welmedTextSecondary,
                            ),
                          ),
                        ),
                      )
                    else
                      ...storage.activeMedicines.map((med) {
                        final rate = storage.computeAdherenceRate(
                            days: 7, medicineId: med.id);
                        final strip = storage.getWeeklyStripForMedicine(med.id);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassPanel(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            med.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: context.welmedTextPrimary),
                                          ),
                                          Text(
                                            '${med.fullDose} • ${med.scheduleTimes.map(TimeUtils.formatTimeString).join(", ")}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: context.welmedTextMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${rate.toInt()}%',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: rate >= 80
                                            ? WelMedTheme.statusTaken
                                            : WelMedTheme.statusLate,
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 10),
                              // 7-day mini bar strip
                              Row(
                                children: strip.map((status) {
                                  final color = status == true
                                      ? WelMedTheme.statusTaken
                                      : (status == false
                                          ? WelMedTheme.statusLate
                                          : WelMedTheme.border);
                                  return Expanded(
                                    child: Container(
                                      height: 6,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 2),
                                      decoration: BoxDecoration(
                                        color: color,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatTile(
      BuildContext context, String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Semantics(
        label: '$label: $value',
        child: GlassPanel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Column(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 6),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold, color: context.welmedTextPrimary)),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    TextStyle(fontSize: 10.5, color: context.welmedTextMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
