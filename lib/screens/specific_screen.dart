import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../widgets/adherence_ring.dart';
import '../widgets/weekly_strip.dart';
import '../widgets/medicine_visual_widget.dart';
import '../widgets/glass_panel.dart';
import '../core/time_utils.dart';
import 'add_medicine_screen.dart';
import 'settings_screen.dart';

class SpecificScreen extends StatefulWidget {
  const SpecificScreen({super.key});

  @override
  State<SpecificScreen> createState() => _SpecificScreenState();
}

class _SpecificScreenState extends State<SpecificScreen> {
  int _selectedMedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();
    final medicines = storage.activeMedicines;

    if (medicines.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Treatment Analysis'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings & Menu',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: GlassPanel(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: WelMedTheme.primaryMaroon.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.medication,
                        size: 48, color: context.welmedPrimary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your Medicine Cabinet is Empty',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.welmedTextPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add your first prescription or supplement to unlock detailed adherence analytics, weekly intake strips, and personalized clinical insights.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13, color: context.welmedTextSecondary),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const AddMedicineScreen()),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Get Started — Add Medicine'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WelMedTheme.primaryMaroon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_selectedMedIndex >= medicines.length) {
      _selectedMedIndex = 0;
    }

    return ListenableBuilder(
      listenable: storage,
      builder: (context, _) {
        final currentMeds = storage.activeMedicines;
        if (currentMeds.isEmpty) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(title: const Text('Medicine Details')),
            body: const Center(child: Text('No active medicines.')),
          );
        }
        final safeIndex = _selectedMedIndex.clamp(0, currentMeds.length - 1);
        final med = currentMeds[safeIndex];
        final snapshot = storage.intelligence;
        final medIntel = snapshot.medicineAnalytics[med.id];
        final adherence = medIntel?.adherenceRate ?? 0.0;
        final strip = medIntel?.weeklyStrip ?? List.filled(7, null);
        final mood = medIntel?.moodImpactLabel ?? 'Stable';

        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TREATMENT ANALYSIS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: context.welmedPrimary,
                  ),
                ),
                Text(
                  'Specific Care',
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
                icon: Icon(Icons.archive_outlined,
                    color: context.welmedPrimary),
                tooltip: 'Archive Course',
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('Archive ${med.name}?'),
                      content: const Text(
                        'This course will move to Archived status to preserve your clinical records for PDF export.',
                      ),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel')),
                        ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Archive')),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await storage.archiveMedicine(med.id);
                    setState(() => _selectedMedIndex = 0);
                  }
                },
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
                // Medicine Selector Tabs at Top (+ Add)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...currentMeds.asMap().entries.map((entry) {
                        final index = entry.key;
                        final m = entry.value;
                        final isSelected = index == safeIndex;

                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(m.name),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedMedIndex = index);
                              }
                            },
                            selectedColor: context.welmedPrimary,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : WelMedTheme.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              fontSize: 13,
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
                      IconButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const AddMedicineScreen()),
                        ),
                        icon: Icon(Icons.add_circle,
                            color: context.welmedPrimary, size: 28),
                        tooltip: 'Add Medicine',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Hero Compliance Ring & Vitals Card (GlassPanel)
                GlassPanel(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'WEEKLY ADHERENCE',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.3,
                                  color: context.welmedTextMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${adherence.toInt()}%',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: context.welmedTextPrimary,
                                  letterSpacing: -1.0,
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: (adherence >= 80
                                          ? WelMedTheme.statusTaken
                                          : WelMedTheme.terracotta)
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  adherence >= 90
                                      ? 'Excellent — TOP TIER'
                                      : (adherence >= 75
                                          ? 'Good Consistency'
                                          : 'Building Routine'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: adherence >= 80
                                        ? WelMedTheme.statusTaken
                                        : WelMedTheme.terracotta,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AdherenceRing(
                            score: adherence,
                            size: 92,
                            strokeWidth: 9,
                            showLabel: false,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Divider(color: context.welmedBorder),
                      const SizedBox(height: 10),
                      // Next Dose, Total Doses, Streak, Mood Impact
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _metricCol(
                              context,
                              'Next Dose',
                              med.scheduleTimes.isNotEmpty
                                  ? TimeUtils.formatTimeString(
                                      med.scheduleTimes.first)
                                  : '--'),
                          _metricCol(
                              context,
                              'Progress',
                              medIntel?.progressFraction ??
                                  storage.getMedicineProgress(med)),
                          _metricCol(context, 'Streak',
                              '${medIntel?.currentStreakDays ?? 0}d'),
                          _metricCol(context, 'Mood Impact', mood),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Weekly Strip (M T W T F S S)
                GlassPanel(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Weekly Adherence Strip',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      WeeklyStrip(
                        dayStatus: strip,
                        currentDayIndex:
                            (DateTime.now().weekday - 1).clamp(0, 6),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // AI Insight Card (Sanctuary Teal)
                GlassPanel(
                  backgroundColor:
                      const Color(0xFF005860).withValues(alpha: 0.10),
                  border: Border.all(
                      color: const Color(0xFF005860).withValues(alpha: 0.25),
                      width: 1.2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.auto_awesome,
                          color: Color(0xFF005860), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Consistency is stabilizing your system.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF005860),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDoseInstruction(med.specialInstructions),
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

                // Medicine Visual Representation & Description Block
                GlassPanel(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          MedicineVisualWidget(type: med.formVisual, size: 54),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${med.name} ${med.fullDose}',
                                  style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  med.formVisual.displayName,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: context.welmedTextMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        med.clinicalExplanation,
                        style: TextStyle(
                            fontSize: 13,
                            color: context.welmedTextSecondary,
                            height: 1.4),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _instructionChip(Icons.access_time,
                              'Times: ${med.scheduleTimes.map(TimeUtils.formatTimeString).join(", ")}'),
                          _instructionChip(
                              Icons.restaurant, med.specialInstructions),
                          _instructionChip(Icons.date_range,
                              '${med.durationDays} days total'),
                        ],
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

  String _formatDoseInstruction(String instructions) {
    final trimmed = instructions.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'none') {
      return 'Take your next dose with a full glass of water.';
    }
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('with ') ||
        lower.startsWith('before ') ||
        lower.startsWith('after ') ||
        lower.startsWith('on ')) {
      return 'Take your next dose $lower.';
    }
    return 'Take your next dose with $lower.';
  }

  Widget _metricCol(BuildContext context, String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: context.welmedTextPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(fontSize: 11, color: context.welmedTextMuted),
        ),
      ],
    );
  }

  Widget _instructionChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.welmedBadgeBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WelMedTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.welmedPrimary),
          const SizedBox(width: 6),
          Text(label,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
