import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/supabase_service.dart';
import 'services/windows_scheduler_service.dart';
import 'screens/alarm_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:workmanager/workmanager.dart';

/// Global navigator key — lets us push routes from notification callbacks
/// without a BuildContext.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Global notifier to switch tabs on MainNavigationScreen:
/// 0: HOME, 1: MY MEDS, 2: INSIGHTS (overall), 3: TODAY (checklist)
final ValueNotifier<int> mainTabNotifier = ValueNotifier<int>(0);

// ── Android Background Worker ──────────────────────────────────────────────
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    tz.initializeTimeZones();
    final storage = StorageService();
    await storage.init();
    final notif = NotificationService();
    await notif.init();
    await notif.evaluateAllTriggers();
    return Future.value(true);
  });
}

// ── Notification tap handler ───────────────────────────────────────────────
/// Routes notification payloads to the correct screen.
///
/// Payload formats:
///   'alarm|<medId>|<HH:MM>'  → Full-screen AlarmScreen for that medicine
///   'checklist'               → Main nav (medication list tab)
///   'overall'                 → Main nav (analytics tab)
///   'settings'                → SettingsScreen (Google Review Prompt, Type 8)
///   anything else             → Main nav default
void _handleNotificationTap(String payload) {
  final nav = navigatorKey.currentState;
  if (nav == null) return;

  if (payload.startsWith('alarm')) {
    // Parse: alarm|<medId>|<timeStr>
    final parts = payload.split('|');
    final medId = parts.length > 1 ? parts[1] : null;
    final timeStr = parts.length > 2 ? parts[2] : null;

    DateTime? scheduledTime;
    if (timeStr != null) {
      final tp = timeStr.split(':');
      if (tp.length == 2) {
        final now = DateTime.now();
        scheduledTime = DateTime(
          now.year, now.month, now.day,
          int.tryParse(tp[0]) ?? 0,
          int.tryParse(tp[1]) ?? 0,
        );
      }
    }

    nav.push(MaterialPageRoute(
      builder: (_) => AlarmScreen(
        focusMedicineId: medId,
        focusScheduledTime: scheduledTime,
      ),
    ));
  } else if (payload == 'settings') {
    // Google Review Prompt (Type 8) — open Settings screen directly
    nav.push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  } else if (payload == 'overall') {
    mainTabNotifier.value = 2;
    nav.popUntil((route) => route.isFirst);
  } else if (payload == 'checklist') {
    mainTabNotifier.value = 3;
    nav.popUntil((route) => route.isFirst);
  } else if (payload == 'home') {
    mainTabNotifier.value = 0;
    nav.popUntil((route) => route.isFirst);
  } else {
    // Default fallback: return to root nav
    nav.popUntil((route) => route.isFirst);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();

  // ── Background worker (Android only) ──────────────────────────────────────
  // Wrapped in try/catch: on some devices Workmanager throws if the task is
  // already registered with different constraints from a previous install.
  if (!kIsWeb && Platform.isAndroid) {
    try {
      Workmanager().initialize(callbackDispatcher);
      Workmanager().registerPeriodicTask(
        '1',
        'welmedBackgroundCheck',
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (e) {
      debugPrint('[WelMed] Workmanager init failed (non-fatal): $e');
    }
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // ── Local storage (SharedPreferences) — must not fail ─────────────────────
  final storage = StorageService();
  await storage.init();
  await storage.recordAppOpen();

  // ── Supabase — network call, safe to fail on first launch ─────────────────
  try {
    await SupabaseService.init();
  } catch (e) {
    debugPrint('[WelMed] Supabase init failed (non-fatal): $e');
  }

  // ── Notifications ─────────────────────────────────────────────────────────
  try {
    await NotificationService().init(
      onTap: (payload) => _handleNotificationTap(payload),
    );
  } catch (e) {
    debugPrint('[WelMed] NotificationService init failed (non-fatal): $e');
  }

  if (!kIsWeb && Platform.isWindows) {
    try {
      WindowsSchedulerService.setTapCallback((payload) {
        NotificationService().onNotificationTap?.call(payload);
      });
    } catch (e) {
      debugPrint('[WelMed] WindowsScheduler init failed (non-fatal): $e');
    }
  }

  runApp(WelMedApp(hasCompletedOnboarding: storage.hasCompletedOnboarding));
}

class WelMedApp extends StatelessWidget {
  final bool hasCompletedOnboarding;
  final bool showSplash;

  const WelMedApp({
    super.key,
    required this.hasCompletedOnboarding,
    this.showSplash = true,
  });

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();
    return ListenableBuilder(
      listenable: storage,
      builder: (context, _) {
        return MaterialApp(
          title: 'WelMed',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: WelMedTheme.getLightTheme(),
          darkTheme: WelMedTheme.getDarkTheme(),
          themeMode: storage.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: showSplash
              ? SplashScreen(hasCompletedOnboarding: hasCompletedOnboarding)
              : (hasCompletedOnboarding
                  ? const MainNavigationScreen()
                  : const OnboardingScreen()),
          routes: {
            '/main': (_) => const MainNavigationScreen(),
            '/onboarding': (_) => const OnboardingScreen(),
          },
        );
      },
    );
  }
}
