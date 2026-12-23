import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../widgets/sanctuary_background.dart';
import 'home_screen.dart';
import 'specific_screen.dart';
import 'overall_screen.dart';
import 'checklist_screen.dart';
import 'add_medicine_screen.dart';
import '../widgets/unscheduled_dose_modal.dart';
import '../widgets/ask_doctor_modal.dart';
import '../widgets/notification_banner.dart';
import '../main.dart' show mainTabNotifier;

import '../services/notification_service.dart';
import '../services/storage_service.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;
  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addObserver(this);

    // Sync tab changes triggered from external notifications
    mainTabNotifier.addListener(_onMainTabChanged);

    // Wire in-app notification banner with expandable full description toggle
    NotificationService().onInAppNotification = (title, message, type) {
      if (!mounted) return;
      NotificationBannerManager.show(
        context,
        title: title,
        message: message,
        type: type,
        onView: () {
          if (type == WelMedNotificationType.weeklySummary) {
            setState(() => _currentIndex = 2); // INSIGHTS / OVERALL
            mainTabNotifier.value = 2;
          } else {
            setState(() => _currentIndex = 3); // TODAY / CHECKLIST
            mainTabNotifier.value = 3;
          }
        },
      );
    };
  }

  void _onMainTabChanged() {
    if (mounted && _currentIndex != mainTabNotifier.value) {
      setState(() => _currentIndex = mainTabNotifier.value);
    }
  }

  @override
  void dispose() {
    mainTabNotifier.removeListener(_onMainTabChanged);
    NotificationBannerManager.dismiss();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      StorageService().recordAppOpen();
      NotificationService().evaluateAllTriggers();
    }
  }

  void _showQuickActionSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Quick Actions',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: context.welmedTextPrimary),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: WelMedTheme.primaryMaroon.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add_circle,
                      color: WelMedTheme.primaryMaroon),
                ),
                title: Text('Add New Medication',
                    style: TextStyle(fontWeight: FontWeight.bold, color: context.welmedTextPrimary)),
                subtitle: Text(
                    'Choose form visual and configure intake schedule',
                    style: TextStyle(color: context.welmedTextSecondary)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AddMedicineScreen()));
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: WelMedTheme.statusTaken.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.healing, color: WelMedTheme.statusTaken),
                ),
                title: Text('Log Unscheduled Dose',
                    style: TextStyle(fontWeight: FontWeight.bold, color: context.welmedTextPrimary)),
                subtitle:
                    Text('Record PRN or off-schedule dose deviation', style: TextStyle(color: context.welmedTextSecondary)),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                      context: context,
                      builder: (_) => const UnscheduledDoseModal());
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.psychology, color: Colors.blue),
                ),
                title: Text('Ask My Doctor / Note',
                    style: TextStyle(fontWeight: FontWeight.bold, color: context.welmedTextPrimary)),
                subtitle:
                    Text('Capture in-the-moment question or symptom', style: TextStyle(color: context.welmedTextSecondary)),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                      context: context, builder: (_) => const AskDoctorModal());
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(
          onNavigateToChecklist: () => setState(() => _currentIndex = 3)),
      const SpecificScreen(),
      const OverallScreen(),
      const ChecklistScreen(),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showQuickActionSheet,
          tooltip: 'Quick Actions',
          backgroundColor: context.welmedPrimary,
          foregroundColor: Colors.white,
          elevation: 6,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: const Icon(Icons.add, size: 28),
        ),
        bottomNavigationBar: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Builder(
              builder: (context) {
                final isLowEnd = StorageService().lowEndDeviceMode;
                final navBarContainer = Container(
                  padding: const EdgeInsets.only(top: 6, bottom: 8),
                  decoration: BoxDecoration(
                    color: isLowEnd
                        ? (isDark ? const Color(0xFF1E211B) : Colors.white)
                        : (isDark
                            ? const Color(0xFF1E211B).withValues(alpha: 0.85)
                            : Colors.white.withValues(alpha: 0.75)),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(32)),
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.white.withValues(alpha: 0.8),
                        width: 1.5,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF241D1B).withValues(alpha: isLowEnd ? 0.04 : 0.08),
                        blurRadius: isLowEnd ? 8 : 16,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: BottomNavigationBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    currentIndex: _currentIndex,
                    onTap: (index) {
                      HapticFeedback.selectionClick();
                      setState(() => _currentIndex = index);
                    },
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.home_outlined),
                        activeIcon: Icon(Icons.home),
                        label: 'HOME',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.medical_services_outlined),
                        activeIcon: Icon(Icons.medical_services),
                        label: 'MY MEDS',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.analytics_outlined),
                        activeIcon: Icon(Icons.analytics),
                        label: 'INSIGHTS',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.fact_check_outlined),
                        activeIcon: Icon(Icons.fact_check),
                        label: 'TODAY',
                      ),
                    ],
                  ),
                );

                if (isLowEnd) {
                  return navBarContainer;
                }

                return ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(32)),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: navBarContainer,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
