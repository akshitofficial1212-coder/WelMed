import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/time_utils.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../widgets/google_review_popup.dart';
import '../widgets/medicine_visual_widget.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DATA MODEL: a pending dose that needs to be logged
// ─────────────────────────────────────────────────────────────────────────────
class _PendingDose {
  final Medicine medicine;
  final DateTime scheduledTime;
  final String timeStr;
  final bool isLate;       // true if past scheduled time without logging
  final Duration overdue;  // how long ago (zero if upcoming)

  _PendingDose({
    required this.medicine,
    required this.scheduledTime,
    required this.timeStr,
    required this.isLate,
    required this.overdue,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// ALARM SCREEN
// ─────────────────────────────────────────────────────────────────────────────
/// Full-screen alarm that appears over the lock screen when a dose is due.
///
/// Shows ALL currently due/late medicines in a swipeable PageView.
/// Each page = one medicine to log.
///
/// Navigation:
///   • Launched automatically via fullScreenIntent on Android
///   • Pushed when user taps the notification (iOS/Android/Windows)
///   • Accessible from the main checklist screen
class AlarmScreen extends StatefulWidget {
  /// If launched from a specific notification, pre-focus this medicine.
  final String? focusMedicineId;
  final DateTime? focusScheduledTime;

  const AlarmScreen({
    super.key,
    this.focusMedicineId,
    this.focusScheduledTime,
  });

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  final StorageService _storage = StorageService();
  List<_PendingDose> _pendingDoses = [];
  int _currentPage = 0;

  // Tracks which dose IDs have been actioned this session (so they vanish)
  final Set<String> _actionedKeys = {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.92, end: 1.08)
        .animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

    _buildPendingList();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // BUILD PENDING DOSE LIST
  // ──────────────────────────────────────────────────────────────────────────

  void _buildPendingList() {
    final now = DateTime.now();
    final doses = <_PendingDose>[];

    for (final med in _storage.activeMedicines) {
      for (final timeStr in med.scheduleTimes) {
        final parts = timeStr.split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]) ?? 0;
        final minute = int.tryParse(parts[1]) ?? 0;
        final scheduled = DateTime(now.year, now.month, now.day, hour, minute);

        // Upcoming (within next 10 min) OR late (up to 4 hours overdue)
        final diff = now.difference(scheduled);
        final isUpcoming = diff.isNegative && diff.abs().inMinutes <= 10;
        final isLate = !diff.isNegative && diff.inHours < 4;

        if (!isUpcoming && !isLate) continue;
        if (_storage.isDoseTakenToday(med.id, timeStr)) continue;

        final key = '${med.id}|$timeStr';
        if (_actionedKeys.contains(key)) continue;

        doses.add(_PendingDose(
          medicine: med,
          scheduledTime: scheduled,
          timeStr: timeStr,
          isLate: isLate,
          overdue: isLate ? diff : Duration.zero,
        ));
      }
    }

    // Sort: late doses first (most overdue at front), then upcoming by time
    doses.sort((a, b) {
      if (a.isLate && !b.isLate) return -1;
      if (!a.isLate && b.isLate) return 1;
      return a.scheduledTime.compareTo(b.scheduledTime);
    });

    // If launched from a specific notification, put that medicine first
    if (widget.focusMedicineId != null) {
      final idx = doses.indexWhere((d) => d.medicine.id == widget.focusMedicineId);
      if (idx > 0) {
        final focused = doses.removeAt(idx);
        doses.insert(0, focused);
      }
    }

    setState(() {
      _pendingDoses = doses;
      _currentPage = 0;
    });

    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // ACTIONS
  // ──────────────────────────────────────────────────────────────────────────

  void _takeDose(_PendingDose dose) {
    HapticFeedback.heavyImpact();
    _storage.logDose(
      medicineId: dose.medicine.id,
      scheduledTime: dose.scheduledTime,
      recordedTime: DateTime.now(),
      status: DoseStatus.taken,
      notes: 'Confirmed from alarm screen',
    );
    _actionedKeys.add('${dose.medicine.id}|${dose.timeStr}');
    GoogleReviewPopup.checkAndShow(context, _storage);
    _advance('Logged ${dose.medicine.name} ✓', WelMedTheme.statusTaken);
  }

  void _snoozeDose(_PendingDose dose, int minutes) {
    HapticFeedback.mediumImpact();
    // Re-trigger the notification after [minutes] delay
    Future.delayed(Duration(minutes: minutes), () {
      // Fire snooze notification after the delay (regardless of widget state)
      NotificationService().fireSnoozeNotification(dose.medicine, dose.timeStr, minutes);
    });
    _actionedKeys.add('${dose.medicine.id}|${dose.timeStr}');
    _advance('Snoozed ${dose.medicine.name} for ${minutes}m', WelMedTheme.primaryMaroon);
  }

  void _skipDose(_PendingDose dose) {
    HapticFeedback.mediumImpact();
    _storage.logDose(
      medicineId: dose.medicine.id,
      scheduledTime: dose.scheduledTime,
      recordedTime: DateTime.now(),
      status: DoseStatus.skipped,
      notes: 'Skipped from alarm screen',
    );
    _actionedKeys.add('${dose.medicine.id}|${dose.timeStr}');
    _advance('Skipped ${dose.medicine.name}', WelMedTheme.statusLate);
  }

  void _advance(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    // Rebuild pending list
    _buildPendingList();

    // If no more doses, close
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      if (_pendingDoses.isEmpty) {
        Navigator.of(context).pop();
      }
    });
  }

  // ──────────────────────────────────────────────────────────────────────────
  // BUILD
  // ──────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // If no pending doses at all, show a dismissible "all clear" view
    if (_pendingDoses.isEmpty) {
      return _buildAllClear(theme);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F0A14),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(theme),
            // ─── Medicine carousel ──────────────────────────────────────────
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: _pendingDoses.length,
                itemBuilder: (context, index) {
                  return _buildDosePage(_pendingDoses[index], index, theme);
                },
              ),
            ),
            // ─── Page dots ─────────────────────────────────────────────────
            if (_pendingDoses.length > 1) _buildPageDots(theme),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // HEADER
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildHeader(ThemeData theme) {
    final lateCount = _pendingDoses.where((d) => d.isLate).length;
    final upcomingCount = _pendingDoses.where((d) => !d.isLate).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        children: [
          // Top row: time + dismiss
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StreamBuilder<DateTime>(
                stream: Stream.periodic(
                    const Duration(seconds: 1), (_) => DateTime.now()),
                initialData: DateTime.now(),
                builder: (_, snap) => Text(
                  TimeUtils.formatDateTime(snap.data ?? DateTime.now()),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                    letterSpacing: 1,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white54),
                tooltip: 'Dismiss',
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Summary badges
          Row(
            children: [
              if (lateCount > 0)
                _badge(
                  '$lateCount LATE',
                  const Color(0xFFFF4444),
                  Icons.warning_amber_rounded,
                ),
              if (lateCount > 0 && upcomingCount > 0)
                const SizedBox(width: 8),
              if (upcomingCount > 0)
                _badge(
                  '$upcomingCount DUE SOON',
                  const Color(0xFFE07364),
                  Icons.alarm_rounded,
                ),
              const Spacer(),
              if (_pendingDoses.length > 1)
                Text(
                  '${_currentPage + 1} / ${_pendingDoses.length}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // DOSE PAGE (one per medicine)
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildDosePage(_PendingDose dose, int index, ThemeData theme) {
    final isLate = dose.isLate;
    final accentColor = isLate ? const Color(0xFFFF4444) : WelMedTheme.primaryMaroon;
    final statusLabel = isLate
        ? _overdueLabel(dose.overdue)
        : 'Due at ${dose.timeStr}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 8),

          // ─── Medicine card ──────────────────────────────────────────────
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1C1128),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.35),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.12),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Status pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: accentColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLate
                              ? Icons.warning_amber_rounded
                              : Icons.alarm_on_rounded,
                          color: accentColor,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel.toUpperCase(),
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Animated pill/medicine visual
                  ScaleTransition(
                    scale: _pulseAnim,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: accentColor.withValues(alpha: 0.3),
                            width: 2),
                      ),
                      child: Center(
                        child: MedicineVisualWidget(
                          type: dose.medicine.formVisual,
                          size: 58,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Medicine name
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      dose.medicine.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Dose details
                  Text(
                    dose.medicine.fullDose,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dose.medicine.category.displayName,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  // Special instructions
                  if (dose.medicine.specialInstructions.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline,
                              size: 15, color: Colors.white70),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              dose.medicine.specialInstructions,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Colors.white60,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ─── Action buttons ─────────────────────────────────────────────
          _buildActions(dose, accentColor),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildActions(_PendingDose dose, Color accentColor) {
    return Column(
      children: [
        // PRIMARY: Take dose
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _takeDose(dose),
            icon: const Icon(Icons.check_circle_rounded, size: 22),
            label: const Text(
              'LOG AS TAKEN',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: WelMedTheme.statusTaken,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              elevation: 6,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // SECONDARY ROW: Snooze options + Skip
        Row(
          children: [
            // Snooze 5 min
            Expanded(
              child: _outlineBtn(
                icon: Icons.snooze_rounded,
                label: 'Snooze\n5 min',
                color: Colors.white70,
                onTap: () => _snoozeDose(dose, 5),
              ),
            ),
            const SizedBox(width: 8),
            // Snooze 15 min
            Expanded(
              child: _outlineBtn(
                icon: Icons.bedtime_outlined,
                label: 'Snooze\n15 min',
                color: Colors.white54,
                onTap: () => _snoozeDose(dose, 15),
              ),
            ),
            const SizedBox(width: 8),
            // Skip
            Expanded(
              child: _outlineBtn(
                icon: Icons.close_rounded,
                label: 'Skip\nDose',
                color: WelMedTheme.statusLate.withValues(alpha: 0.85),
                borderColor: WelMedTheme.statusLate.withValues(alpha: 0.4),
                onTap: () => _confirmSkip(dose),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _outlineBtn({
    required IconData icon,
    required String label,
    required Color color,
    Color? borderColor,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: BorderSide(
            color: borderColor ?? Colors.white.withValues(alpha: 0.15),
            width: 1.2),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // SKIP CONFIRMATION
  // ──────────────────────────────────────────────────────────────────────────

  void _confirmSkip(_PendingDose dose) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1128),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(Icons.warning_amber_rounded,
                color: Color(0xFFFF4444), size: 40),
            const SizedBox(height: 12),
            Text(
              'Skip ${dose.medicine.name}?',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This will be recorded as a missed dose and affect your adherence score.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _skipDose(dose);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF4444),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Yes, Skip',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // PAGE DOTS
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildPageDots(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        _pendingDoses.length,
        (i) {
          final isCurrent = i == _currentPage;
          final dose = _pendingDoses[i];
          final dotColor = dose.isLate
              ? const Color(0xFFFF4444)
              : WelMedTheme.primaryMaroon;
          return GestureDetector(
            onTap: () =>
                _pageController.animateToPage(i,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isCurrent ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: isCurrent
                    ? dotColor
                    : dotColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          );
        },
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // ALL CLEAR SCREEN
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildAllClear(ThemeData theme) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0A14),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: WelMedTheme.statusTaken.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: WelMedTheme.statusTaken, size: 54),
              ),
              const SizedBox(height: 24),
              const Text(
                'All doses logged!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Great job staying on track today.',
                style: TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 40),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white24),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // HELPERS
  // ──────────────────────────────────────────────────────────────────────────

  String _overdueLabel(Duration d) {
    if (d.inMinutes < 60) return '${d.inMinutes}m overdue';
    if (d.inHours < 2) return '${d.inHours}h ${d.inMinutes % 60}m overdue';
    return '${d.inHours}h overdue';
  }
}
