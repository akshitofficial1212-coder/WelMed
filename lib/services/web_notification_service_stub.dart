// Stub implementation of WebNotificationService for non-web platforms.
// dart:js_interop is web-only, so all methods here are no-ops.

/// Stub WebNotificationService — used on Android, iOS, Windows, macOS, Linux.
/// All operations are no-ops; the real implementation lives in
/// web_notification_service.dart and is only compiled for the web target.
class WebNotificationService {
  WebNotificationService._();

  static bool get isSupported => false;

  static String get permissionState => 'denied';

  static Future<bool> requestPermission() async => false;

  static Future<void> showNotification({
    required String title,
    required String body,
    required String payload,
    bool isAlarm = false,
  }) async {}

  static void setTapCallback(void Function(String payload) cb) {}
}
