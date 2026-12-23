import 'package:flutter/foundation.dart';

// dart:js_interop is the modern replacement for dart:js (Dart 3+)
import 'dart:js_interop';

// ──────────────────────────────────────────────────────────────────────────────
// TOP-LEVEL JS INTEROP BINDINGS
// @JS() external declarations MUST be at top-level or in a @JS()-annotated class
// ──────────────────────────────────────────────────────────────────────────────

@JS('Notification.permission')
external String? _getNotificationPermission();

@JS('Notification.requestPermission')
external void _requestNotificationPermission();

/// Calls window.welmedShowNotification() defined in web/index.html
@JS('welmedShowNotification')
external void _welmedShowNotification(
  String title,
  String body,
  String payload,
  bool isAlarm,
);

/// Calls window.welmedAddTapListener() defined in web/index.html
@JS('welmedAddTapListener')
external void _addWelmedTapListener(JSFunction callback);

// ──────────────────────────────────────────────────────────────────────────────
// SERVICE CLASS (pure Dart — no JS annotations here)
// ──────────────────────────────────────────────────────────────────────────────

/// WelMed Web Notification Service
///
/// Bridges Flutter notification triggers to native Chrome/browser notifications
/// using the Web Notification API + Service Worker registered in index.html.
///
/// Delivery matrix on Chrome (localhost or deployed):
///   ✅  Tab open & focused    — immediate native toast (bottom-right corner)
///   ✅  Tab open, background  — Service Worker showNotification() (OS-level)
///   ✅  Tab minimised         — Service Worker showNotification() (OS-level)
///   ❌  Browser fully closed  — Requires a Push server (future feature)
///
/// The actual JS logic lives in web/index.html (window.welmedShowNotification)
/// and web/welmed_sw.js (Service Worker). This Dart class is just the bridge.
class WebNotificationService {
  WebNotificationService._();

  /// True only when running as a web app.
  static bool get isSupported => kIsWeb;

  // ════════════════════════════════════════════════════════════════════════════
  // PUBLIC API
  // ════════════════════════════════════════════════════════════════════════════

  /// Returns the current browser notification permission:
  /// 'granted', 'denied', or 'default'.
  static String get permissionState {
    if (!isSupported) return 'denied';
    try {
      final val = _getNotificationPermission();
      return val ?? 'default';
    } catch (_) {
      return 'default';
    }
  }

  /// Request the browser notification permission.
  /// Chrome requires a user gesture on the very first call.
  /// Returns true if permission is 'granted'.
  static Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      final state = permissionState;
      if (state == 'granted') return true;
      if (state == 'denied') return false;
      // Call Notification.requestPermission() via the JS helper in index.html
      _requestNotificationPermission();
      // Give Chrome time to show the prompt and user to respond
      await Future.delayed(const Duration(seconds: 1));
      return permissionState == 'granted';
    } catch (e) {
      debugPrint('[WelMed/WebNotif] requestPermission error: $e');
      return false;
    }
  }

  /// Show a native browser notification.
  ///
  /// Delegates entirely to window.welmedShowNotification() defined in
  /// web/index.html which routes through the Service Worker for
  /// background-tab delivery.
  static Future<void> showNotification({
    required String title,
    required String body,
    required String payload,
    bool isAlarm = false,
  }) async {
    if (!isSupported) return;
    try {
      // Request permission if needed (no-ops if already granted/denied)
      final granted = await requestPermission();
      if (!granted) {
        debugPrint('[WelMed/WebNotif] Permission not granted');
        return;
      }

      // Call the JS global helper defined in index.html
      _welmedShowNotification(title, body, payload, isAlarm);
      debugPrint('[WelMed/WebNotif] Dispatched: $title');
    } catch (e) {
      debugPrint('[WelMed/WebNotif] showNotification error: $e');
    }
  }

  /// Register a callback invoked when the user taps a browser notification.
  /// Payload maps to a route (e.g. 'checklist', 'overall').
  static void setTapCallback(void Function(String payload) cb) {
    if (!isSupported) return;
    try {
      // Listen for the CustomEvent dispatched by index.html when SW fires a
      // notification-click message back to the page.
      _addWelmedTapListener(cb.toJS);
    } catch (e) {
      debugPrint('[WelMed/WebNotif] setTapCallback error: $e');
    }
  }
}
