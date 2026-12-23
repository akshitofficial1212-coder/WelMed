import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../services/storage_service.dart';
import '../services/pdf_service.dart';
import '../widgets/adherence_heatmap.dart';
import '../widgets/glass_panel.dart';
import 'settings_screen.dart';
import 'add_medicine_screen.dart';

class OverallScreen extends StatefulWidget {
  const OverallScreen({super.key});

  @override
  State<OverallScreen> createState() => _OverallScreenState();
}

class _OverallScreenState extends State<OverallScreen> {
  String? _selectedMedFilter; // null = All Medications

  void _showFamilyShareModal(BuildContext context, StorageService storage) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return GlassPanel(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Family Shareable Snapshot',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Generates a quick adherence summary to share with your family or caregiver.',
                style:
                    TextStyle(fontSize: 13, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.isDark ? const Color(0xFF1F221D) : Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: WelMedTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Patient: ${storage.patient.name}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14, color: context.welmedTextPrimary)),
                    const SizedBox(height: 4),
                    Builder(builder: (context) {
                      // Cache to avoid calling computeAdherenceRate twice
                      final todayAdherence = storage.computeAdherenceRate(days: 1);
                      final isOnTrack = todayAdherence >= 80;
                      return Text(
                        isOnTrack
                            ? 'Today Status: Taking medicines on track (Yes)'
                            : 'Today Status: Doses pending or overdue',
                        style: TextStyle(
                          fontSize: 13,
                          color: isOnTrack
                              ? WelMedTheme.statusTaken
                              : WelMedTheme.statusLate,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    }),
                    const SizedBox(height: 4),
                    Text(
                        'Weekly Adherence: ${storage.computeAdherenceRate(days: 7).toInt()}%',
                        style: TextStyle(fontSize: 13, color: context.welmedTextPrimary)),
                    const SizedBox(height: 4),
                    Text(
                      'Missed / Pending This Week: ${(storage.totalDosesThisWeek - storage.takenDosesThisWeek).clamp(0, 999)}',
                      style: TextStyle(
                          fontSize: 13, color: context.welmedTextSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  final todayAdherence = storage.computeAdherenceRate(days: 1);
                  final weeklyAdherence = storage.computeAdherenceRate(days: 7);
                  final missedDoses = (storage.totalDosesThisWeek - storage.takenDosesThisWeek).clamp(0, 999);
                  final summaryText = 'WelMed Family Health Snapshot\n'
                      'Patient: ${storage.patient.name}\n'
                      'Today: ${todayAdherence >= 80 ? "On track" : "Doses pending/overdue"}\n'
                      'Weekly Adherence: ${weeklyAdherence.toInt()}%\n'
                      'Missed/Pending This Week: $missedDoses';
                  Clipboard.setData(ClipboardData(text: summaryText));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Family snapshot copied to clipboard!'),
                      backgroundColor: WelMedTheme.primaryMaroon,
                    ),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy Snapshot Summary'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: WelMedTheme.primaryMaroon,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();

    return ListenableBuilder(
      listenable: storage,
      builder: (context, _) {
        final medicines = storage.activeMedicines;
        final snapshot = storage.intelligence;
        final heatmapData = snapshot.ninetyDayHeatmap;
        final overallAdherence = _selectedMedFilter != null
            ? (snapshot.medicineAnalytics[_selectedMedFilter]?.adherenceRate ??
                0.0)
            : snapshot.overallCompletionRate;

        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HEALTH GALLERY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: context.welmedPrimary,
                  ),
                ),
                Text(
                  'Overall Performance',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: context.welmedTextPrimary,
                      letterSpacing: -0.8),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.share_outlined,
                    color: context.welmedPrimary),
                tooltip: 'Share with Family',
                onPressed: () => _showFamilyShareModal(context, storage),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Settings & Menu',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Filter Tabs (All Medications | specific medicine names)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All Medications'),
                          selected: _selectedMedFilter == null,
                          onSelected: (selected) {
                            setState(() => _selectedMedFilter = null);
                          },
                          selectedColor: context.welmedPrimary,
                          labelStyle: TextStyle(
                            color: _selectedMedFilter == null
                                ? Colors.white
                                : WelMedTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                          backgroundColor: Colors.white.withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: _selectedMedFilter == null
                                  ? WelMedTheme.primaryMaroon
                                  : Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ),
                      ...medicines.map((m) {
                        final isSelected = _selectedMedFilter == m.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(m.name),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() =>
                                  _selectedMedFilter = selected ? m.id : null);
                            },
                            selectedColor: context.welmedPrimary,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : WelMedTheme.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected
                                    ? WelMedTheme.primaryMaroon
                                    : Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (medicines.isEmpty) ...[
                  GlassPanel(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Icon(Icons.analytics_outlined,
                            size: 40, color: context.welmedPrimary),
                        const SizedBox(height: 10),
                        const Text(
                          'No Active Medications',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Add your prescriptions or supplements to view your 90-day adherence heatmap and clinical consistency grade.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12.5, color: context.welmedTextSecondary),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const AddMedicineScreen()),
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Medication'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: WelMedTheme.primaryMaroon,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 90-Day GitHub-style Heatmap Grid (Integrated in GlassPanel)
                Semantics(
                  label:
                      'Adherence heatmap showing your daily medication compliance over the past ${heatmapData.length} days',
                  child: ExcludeSemantics(
                    child: AdherenceHeatmap(
                      dailyAdherenceScores: heatmapData,
                      percentileText: snapshot.selfComparisonText,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Course Overview Panel
                GlassPanel(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Course Overview',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _statSummary('${snapshot.activeMedicinesCount}',
                              'Active Meds'),
                          _statSummary(
                              '${storage.medicines.length}', 'Prescriptions'),
                          _statSummary(
                              '${snapshot.oldestCourseDay}d', 'Active Course'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Weekly Tip Card (Sanctuary Teal)
                if (medicines.isEmpty)
                  GlassPanel(
                    backgroundColor:
                        WelMedTheme.terracotta.withValues(alpha: 0.08),
                    border: Border.all(
                        color: WelMedTheme.terracotta.withValues(alpha: 0.25),
                        width: 1.2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lock_outline,
                            color: WelMedTheme.terracotta, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Weekly Clinical Tip',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: WelMedTheme.terracotta,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Add your medication to view personalized guidance and adherence trends.',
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
                  )
                else
                  GlassPanel(
                    backgroundColor:
                        const Color(0xFF005860).withValues(alpha: 0.10),
                    border: Border.all(
                        color: const Color(0xFF005860).withValues(alpha: 0.25),
                        width: 1.2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb_outline,
                            color: Color(0xFF005860), size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Weekly Clinical Tip',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF005860),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Taking ${medicines.first.name} with water at consistent times helps your body absorb it effectively.',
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
                const SizedBox(height: 14),

                // Clinical Summary & PDF Export Section (Dark Obsidian Glass Card)
                GlassPanel(
                  backgroundColor:
                      const Color(0xFF1B1D0E).withValues(alpha: 0.85),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.2)),
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: WelMedTheme.primaryMaroon
                                  .withValues(alpha: 0.3),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.description,
                                color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Clinical Summary Report',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'A clear summary for your next doctor consultation. This report aggregates your adherence trends and reported side effects.',
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.85),
                            height: 1.45),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () =>
                                PdfExportService.exportAndPrint(storage),
                            icon: const Icon(Icons.file_download, size: 18),
                            label: const Text('Export PDF',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: WelMedTheme.primaryMaroon,
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                _showFamilyShareModal(context, storage),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.5)),
                            ),
                            child: const Text('Family Link',
                                style: TextStyle(fontSize: 13)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Consistency Grade at Bottom
                GlassPanel(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CONSISTENCY GRADE',
                              style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.3,
                                  color: context.welmedTextMuted),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              overallAdherence >= 85
                                  ? 'Outstanding Adherence'
                                  : 'Consistent Routine',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.bold, color: context.welmedTextPrimary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            snapshot.consistencyGrade,
                            style: TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              color: context.welmedPrimary,
                              letterSpacing: -1.5,
                            ),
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

  Widget _statSummary(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: context.welmedTextPrimary)),
          const SizedBox(height: 2),
          Text(label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: context.welmedTextMuted)),
        ],
      ),
    );
  }
}
