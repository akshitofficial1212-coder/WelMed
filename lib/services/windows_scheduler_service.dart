import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:win_toast/win_toast.dart';

/// WelMed Windows OS-Level Background Notification Scheduler
///
/// Architecture (dual-path for maximum reliability):
///
///   PATH A — win_toast (immediate, while app is open)
///   ──────────────────────────────────────────────────
///   Uses the `win_toast` package (WinRT FFI) to fire native Windows Toast
///   notifications directly into the Action Center the moment a trigger fires.
///
///   PATH B — Windows Task Scheduler + PowerShell (app closed / background)
///   ─────────────────────────────────────────────────────────────────────────
///   On first startup, writes a companion PS1 script to %APPDATA%\WelMed\
///   and registers "WelMed_NotificationCheck" in Windows Task Scheduler
///   (every 15 minutes, SYSTEM account if elevated else current user).
///   The PS1 script reads pending_notifications.json and fires OS Toast
///   Notifications via WinRT even when WelMed is fully closed.
///
/// All 10 WelMed notification types route through this service on Windows.
class WindowsSchedulerService {
  WindowsSchedulerService._();

  static const String _taskName = 'WelMed_NotificationCheck';
  static const String _scriptName = 'welmed_notify.ps1';
  static const String _pendingFile = 'pending_notifications.json';
  static const String _logoFileName = 'welmed_app_icon.png';

  /// AUMID registered with Windows for the Action Center identity.
  static const String _aumid = 'WelMed.MedicationSanctuary';

  static String? _appDataPath;
  static String? _localLogoPath;
  static bool _winToastReady = false;

  // ════════════════════════════════════════════════════════════════════════════
  // PUBLIC API
  // ════════════════════════════════════════════════════════════════════════════

  /// True only on Windows desktop (not web, not Android/iOS).
  static bool get isSupported => !kIsWeb && Platform.isWindows;

  /// Call once on app startup (after StorageService.init).
  /// • Extracts app icon to AppData for WinRT Toast display.
  /// • Initialises win_toast for immediate WinRT toast delivery.
  /// • Writes the PS1 background worker script to AppData.
  /// • Registers the Windows Task Scheduler job (every 15 min).
  static Future<void> initialize() async {
    if (!isSupported) return;
    try {
      final dataDir = await _ensureDataDir();
      await _extractAppIconToAppData(dataDir);

      // ── PATH A: initialise win_toast (WinRT in-process) ──────────────────
      _winToastReady = await WinToast.instance().initialize(
        aumId: _aumid,
        displayName: 'WelMed Medication Sanctuary',
        iconPath: _localLogoPath ?? '',
        clsid: '',      // empty = not a COM-activated UWP app
      );
      debugPrint('[WelMed/WinToast] Initialized: $_winToastReady (Icon: $_localLogoPath)');

      // Wire up notification-tap → in-app navigation
      WinToast.instance().setActivatedCallback((event) {
        // event.argument contains the payload string (e.g. 'checklist', 'overall')
        debugPrint('[WelMed/WinToast] Tapped: ${event.argument}');
        // NotificationService.onNotificationTap is static-accessible via singleton
        // We fire a global tap event here; the UI listens via onNotificationTap.
        _globalTapCallback?.call(event.argument);
      });

      // ── PATH B: Task Scheduler background job ─────────────────────────────
      final scriptPath = '$dataDir\\$_scriptName';
      await _writeNotificationScript(scriptPath);
      await _registerTask(scriptPath);

      debugPrint('[WelMed/WinScheduler] OS task registered: $_taskName');
    } catch (e) {
      debugPrint('[WelMed/WinScheduler] Init error: $e');
    }
  }

  static Future<void> _extractAppIconToAppData(String dataDir) async {
    try {
      final logoFile = File('$dataDir\\$_logoFileName');
      if (!logoFile.existsSync() || logoFile.lengthSync() == 0) {
        final byteData = await rootBundle.load('assets/images/production_logo/app-icon-256.png');
        await logoFile.writeAsBytes(
          byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
          flush: true,
        );
      }
      _localLogoPath = logoFile.path;
    } catch (e) {
      debugPrint('[WelMed/WinScheduler] Failed to extract app icon: $e');
    }
  }

  /// Optional: set a callback that fires when the user taps a Windows Toast.
  /// This mirrors the flutter_local_notifications onDidReceiveNotificationResponse.
  static void Function(String payload)? _globalTapCallback;
  static void setTapCallback(void Function(String payload) cb) {
    _globalTapCallback = cb;
  }

  /// Queue a notification for OS-level delivery on Windows.
  ///
  /// Dual-path delivery:
  ///   1. win_toast (immediate WinRT toast — works while app is open)
  ///   2. JSON queue file (Task Scheduler PS1 delivers it if app closes)
  static Future<void> queueNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
    bool isAlarm = false,  // uses looping alarm sound if true
  }) async {
    if (!isSupported) return;

    // ── PATH A: immediate WinRT toast via win_toast ───────────────────────
    bool toastShown = false;
    if (_winToastReady) {
      try {
        final visualChildren = <ToastVisualBindingChild>[
          ToastVisualBindingChildText(text: title, id: 1),
          ToastVisualBindingChildText(text: body, id: 2),
        ];

        if (_localLogoPath != null && _localLogoPath!.isNotEmpty && File(_localLogoPath!).existsSync()) {
          visualChildren.add(
            ToastVisualBindingChildImage(
              id: 1,
              src: 'file:///$_localLogoPath',
              placement: ToastImagePlacement.appLogoOverride,
              crop: true,
            ),
          );
        }

        final toast = Toast(
          launch: payload,
          scenario: isAlarm ? ToastScenario.alarm : null,
          children: [
            ToastChildVisual(
              binding: ToastVisualBinding(
                children: visualChildren,
              ),
            ),
            ToastChildAudio(
              source: isAlarm
                  ? ToastAudioSource.alarm
                  : ToastAudioSource.defaultSound,
            ),
            // Action buttons for dose reminders
            if (isAlarm)
              ToastChildActions(children: [
                ToastAction(
                  content: 'Take Dose',
                  arguments: 'action=take&payload=$payload',
                  activationType: ToastActionActivationType.protocol,
                ),
                ToastAction(
                  content: 'Snooze 5m',
                  arguments: 'action=snooze&payload=$payload',
                  activationType: ToastActionActivationType.background,
                ),
              ]),
          ],
        );

        await WinToast.instance().showToast(
          toast: toast,
          tag: id.toString(),
          group: 'welmed',
        );
        toastShown = true;
        debugPrint('[WelMed/WinToast] Shown: $title (id=$id)');
      } catch (e) {
        debugPrint('[WelMed/WinToast] Show error: $e — falling back to PS1');
      }
    }

    // ── PATH B: persist to JSON queue for Task Scheduler delivery ONLY IF toast was not already shown
    if (!toastShown) {
      try {
        await _persistToQueue(
            id: id, title: title, body: body, payload: payload, isAlarm: isAlarm);
      } catch (e) {
        debugPrint('[WelMed/WinScheduler] Queue error: $e');
      }
    }
  }

  /// Dismiss a specific notification from the Action Center and queue.
  static Future<void> clearNotification(int id) async {
    if (!isSupported) return;
    try {
      if (_winToastReady) {
        await WinToast.instance()
            .dismiss(tag: id.toString(), group: 'welmed');
      }
    } catch (_) {}

    try {
      final dataDir = await _ensureDataDir();
      final file = File('$dataDir\\$_pendingFile');
      if (!file.existsSync()) return;
      final raw = await file.readAsString();
      final list = _decodeList(raw);
      list.removeWhere((item) => item is Map && item['id'] == id);
      await file.writeAsString(jsonEncode(list), flush: true);
    } catch (e) {
      debugPrint('[WelMed/WinScheduler] clearNotification error: $e');
    }
  }

  /// Dismiss all WelMed notifications from the Action Center.
  static Future<void> clearAll() async {
    if (!isSupported || !_winToastReady) return;
    try {
      await WinToast.instance().clear();
    } catch (_) {}
  }

  /// Remove the Task Scheduler job (called when notifications are disabled).
  static Future<void> unregister() async {
    if (!isSupported) return;
    try {
      await Process.run('schtasks', ['/Delete', '/TN', _taskName, '/F']);
      debugPrint('[WelMed/WinScheduler] Task removed.');
    } catch (e) {
      debugPrint('[WelMed/WinScheduler] Unregister error: $e');
    }
  }

  /// True if the Task Scheduler job exists.
  static Future<bool> isRegistered() async {
    if (!isSupported) return false;
    try {
      final result = await Process.run(
          'schtasks', ['/Query', '/TN', _taskName, '/FO', 'LIST']);
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // PRIVATE — FILE / QUEUE HELPERS
  // ════════════════════════════════════════════════════════════════════════════

  static Future<String> _ensureDataDir() async {
    if (_appDataPath != null) return _appDataPath!;
    final appData = Platform.environment['APPDATA'] ?? '';
    final dir = Directory('$appData\\WelMed');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    _appDataPath = dir.path;
    return _appDataPath!;
  }

  static Future<void> _persistToQueue({
    required int id,
    required String title,
    required String body,
    required String payload,
    bool isAlarm = false,
  }) async {
    final dataDir = await _ensureDataDir();
    final file = File('$dataDir\\$_pendingFile');

    List<dynamic> queue = [];
    if (file.existsSync()) {
      try {
        queue = _decodeList(await file.readAsString());
      } catch (_) {}
    }

    // De-duplicate: same id replaces previous entry
    queue.removeWhere((item) => item is Map && item['id'] == id);
    queue.add({
      'id': id,
      'title': title,
      'body': body,
      'payload': payload,
      'is_alarm': isAlarm,
      'queued_at': DateTime.now().toIso8601String(),
    });

    await file.writeAsString(jsonEncode(queue), flush: true);
  }

  static List<dynamic> _decodeList(String raw) {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is List) return decoded;
    } catch (_) {}
    return [];
  }

  // ════════════════════════════════════════════════════════════════════════════
  // PRIVATE — POWERSHELL / TASK SCHEDULER
  // ════════════════════════════════════════════════════════════════════════════

  /// Writes the standalone PS1 background worker script to %APPDATA%\WelMed\.
  static Future<void> _writeNotificationScript(String scriptPath) async {
    const script = r'''
# ============================================================
# WelMed Background Notification Worker  (welmed_notify.ps1)
# Registered by Windows Task Scheduler — runs every 15 min.
# Fires native OS Toast Notifications even when app is closed.
# ============================================================

$DataDir     = "$env:APPDATA\WelMed"
$PendingFile = "$DataDir\pending_notifications.json"
$AppId       = 'WelMed.MedicationSanctuary'

if (-not (Test-Path $PendingFile)) { exit 0 }

$raw = Get-Content $PendingFile -Raw -ErrorAction SilentlyContinue
if ([string]::IsNullOrWhiteSpace($raw)) { exit 0 }

try   { $items = $raw | ConvertFrom-Json }
catch { exit 0 }

if (-not $items -or $items.Count -eq 0) { exit 0 }

# ── Load WinRT notification assemblies ─────────────────────────────────────
try {
    [void][Windows.UI.Notifications.ToastNotificationManager,
          Windows.UI.Notifications, ContentType = WindowsRuntime]
    [void][Windows.UI.Notifications.ToastNotification,
          Windows.UI.Notifications, ContentType = WindowsRuntime]
    [void][Windows.Data.Xml.Dom.XmlDocument,
          Windows.Data.Xml.Dom, ContentType = WindowsRuntime]
    $WinRtOk = $true
} catch {
    $WinRtOk = $false
}

function Show-WelMedToast {
    param([string]$Title, [string]$Body, [string]$Payload, [bool]$IsAlarm)

    $T = [System.Security.SecurityElement]::Escape($Title)
    $B = [System.Security.SecurityElement]::Escape($Body)
    $P = [System.Security.SecurityElement]::Escape($Payload)
    $ScenarioAttr = if ($IsAlarm) { 'scenario="alarm"' } else { '' }
    $AudioSrc = if ($IsAlarm) {
        'ms-winsoundevent:Notification.Looping.Alarm'
    } else {
        'ms-winsoundevent:Notification.Default'
    }

    if ($WinRtOk) {
        $LogoPath = "$DataDir\welmed_app_icon.png"
        $ImageXml = if (Test-Path $LogoPath) {
            "<image placement=`"appLogoOverride`" hint-crop=`"circle`" src=`"file:///$LogoPath`" />"
        } else { "" }
        $Xml = @"
<toast $ScenarioAttr activationType="protocol" launch="$P">
  <visual>
    <binding template="ToastGeneric">
      <text id="1">$T</text>
      <text id="2">$B</text>
      $ImageXml
    </binding>
  </visual>
  <audio src="$AudioSrc" loop="$IsAlarm"/>
</toast>
"@
        try {
            $Doc = New-Object Windows.Data.Xml.Dom.XmlDocument
            $Doc.LoadXml($Xml)
            $Toast = New-Object Windows.UI.Notifications.ToastNotification($Doc)
            [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($AppId).Show($Toast)
            return
        } catch {}
    }

    # Fallback A: BurntToast PowerShell module (if installed by user)
    if (Get-Module -ListAvailable -Name BurntToast -ErrorAction SilentlyContinue) {
        Import-Module BurntToast -ErrorAction SilentlyContinue
        New-BurntToastNotification -Text $Title, $Body -ErrorAction SilentlyContinue
        return
    }

    # Fallback B: WScript balloon (always works, no WinRT required)
    try {
        $Shell = New-Object -ComObject WScript.Shell
        $Shell.Popup("$Title`n`n$Body", 10, 'WelMed Medication Reminder', 64) | Out-Null
    } catch {}
}

# Fire all pending notifications
foreach ($n in $items) {
    $isAlarm = $false
    if ($n.PSObject.Properties.Name -contains 'is_alarm') {
        $isAlarm = [bool]$n.is_alarm
    }
    Show-WelMedToast -Title $n.title -Body $n.body -Payload $n.payload -IsAlarm $isAlarm
}

# Clear the queue after delivery
'[]' | Set-Content $PendingFile -Encoding UTF8
''';

    await File(scriptPath).writeAsString(script, flush: true);
    debugPrint('[WelMed/WinScheduler] PS1 script written: $scriptPath');
  }

  /// Register (or update) the Windows Task Scheduler job.
  static Future<void> _registerTask(String scriptPath) async {
    // Remove stale entry silently
    await Process.run('schtasks', ['/Delete', '/TN', _taskName, '/F']);

    final baseArgs = [
      '/Create',
      '/TN', _taskName,
      '/TR',
      'powershell.exe -NonInteractive -WindowStyle Hidden '
          '-ExecutionPolicy Bypass -File "$scriptPath"',
      '/SC', 'MINUTE',
      '/MO', '15',
      '/F',
      '/RL', 'HIGHEST',
    ];

    // Try SYSTEM account — fires even when user is not logged in
    final systemResult =
        await Process.run('schtasks', [...baseArgs, '/RU', 'SYSTEM']);

    if (systemResult.exitCode != 0) {
      // Fallback: current-user — fires when user session is active
      await Process.run('schtasks', baseArgs);
      debugPrint('[WelMed/WinScheduler] Registered (current-user fallback).');
    } else {
      debugPrint('[WelMed/WinScheduler] Registered (SYSTEM account).');
    }
  }
}
