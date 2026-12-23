import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/supabase_service.dart';
import '../core/theme.dart';
import '../core/time_utils.dart';
import '../services/storage_service.dart';
import '../services/pdf_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/sanctuary_background.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showDoctorEditModal(BuildContext context, StorageService storage) {
    final formKey = GlobalKey<FormState>();
    final patientNameCtrl = TextEditingController(text: storage.patient.name);
    final doctorNameCtrl =
        TextEditingController(text: storage.patient.doctorName);
    final doctorCodeCtrl =
        TextEditingController(text: storage.patient.doctorCode);
    final adviceCtrl =
        TextEditingController(text: storage.patient.medicalAdvice);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            top: 60,
          ),
          child: GlassPanel(
            backgroundColor: isDark
                ? const Color(0xFF1E211B).withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.95),
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Physician & Patient Profile',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? WelMedTheme.darkTextPrimary
                                : WelMedTheme.textPrimary,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: patientNameCtrl,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Please enter patient name'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Patient Full Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: doctorNameCtrl,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Please enter doctor name'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Primary Doctor / Specialist Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: doctorCodeCtrl,
                      readOnly: storage.patient.doctorCode.isNotEmpty,
                      decoration: InputDecoration(
                        labelText: 'Doctor / Clinic Portal Code',
                        border: const OutlineInputBorder(),
                        filled: storage.patient.doctorCode.isNotEmpty,
                        fillColor: isDark
                            ? Colors.white10
                            : Colors.black.withValues(alpha: 0.05),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: adviceCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Physician Regimen Advice',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          final updated = storage.patient.copyWith(
                            name: patientNameCtrl.text.trim(),
                            doctorName: doctorNameCtrl.text.trim(),
                            doctorCode: doctorCodeCtrl.text.trim(),
                            medicalAdvice: adviceCtrl.text.trim(),
                          );
                          storage.patient = updated;
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Physician details updated successfully'),
                              backgroundColor: WelMedTheme.statusTaken,
                            ),
                          );
                        }
                      },
                      child: const Text('Save Changes'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSecurityCodeModal(BuildContext context, StorageService storage) {
    final codeCtrl = TextEditingController();
    bool isLoading = false;
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                top: 60,
              ),
              child: GlassPanel(
                backgroundColor: isDark
                    ? const Color(0xFF1E211B).withValues(alpha: 0.95)
                    : Colors.white.withValues(alpha: 0.95),
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Security Code',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? WelMedTheme.darkTextPrimary
                                  : WelMedTheme.textPrimary,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: codeCtrl,
                        decoration: InputDecoration(
                          labelText: 'Enter Security Code',
                          border: const OutlineInputBorder(),
                          errorText: errorText,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () async {
                                final code = codeCtrl.text.trim();
                                if (code.isEmpty) return;

                                setState(() {
                                  isLoading = true;
                                  errorText = null;
                                });

                                try {
                                  final profile =
                                      await SupabaseService.lookupSecurityCode(
                                          code);
                                  if (profile != null) {
                                    storage.patient = storage.patient.copyWith(
                                      doctorCode: code,
                                      doctorName: profile.doctorDisplayName,
                                      medicalAdvice: profile.generalInsight,
                                      googleReviewUrl: profile.googleReviewUrl,
                                      clinicName: profile.clinicName ?? '',
                                      hasFetchedFromServer: true,
                                    );
                                    if (ctx.mounted) {
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Connected to physician successfully!'),
                                          backgroundColor:
                                              WelMedTheme.statusTaken,
                                        ),
                                      );
                                    }
                                  } else {
                                    setState(() {
                                      isLoading = false;
                                      errorText =
                                          'Invalid or not found security code.';
                                    });
                                  }
                                } catch (e) {
                                  setState(() {
                                    isLoading = false;
                                    errorText =
                                        'Network error. Please try again.';
                                  });
                                }
                              },
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Verify & Connect'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _exportJsonBackup(BuildContext context, StorageService storage) {
    final payload = {
      'patient': storage.patient.toJson(),
      'medicines': storage.medicines.map((m) => m.toJson()).toList(),
      'dose_records_count': storage.doseRecords.length,
      'exported_at': DateTime.now().toIso8601String(),
      'app_version': '1.0.0+1',
      'engine': 'WelMed Offline-First Clinical Core',
    };
    final prettyJson = const JsonEncoder.withIndent('  ').convert(payload);

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor:
              isDark ? WelMedTheme.darkSurface : WelMedTheme.surface,
          title: const Text('Export Data Backup (JSON)'),
          content: SizedBox(
            width: MediaQuery.of(ctx).size.width * 0.9 > 420
                ? 420
                : MediaQuery.of(ctx).size.width * 0.9,
            height: 260,
            child: SingleChildScrollView(
              child: SelectableText(
                prettyJson,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: prettyJson));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Backup JSON copied to clipboard!'),
                    backgroundColor: WelMedTheme.primaryMaroon,
                  ),
                );
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy JSON'),
              style: ElevatedButton.styleFrom(
                backgroundColor: WelMedTheme.primaryMaroon,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  void _confirmResetData(BuildContext context, StorageService storage) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you sure?'),
        content: const Text(
            'This action cannot be undone. All your data will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              storage.resetToDefaults();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                (route) => false,
              );
            },
            style:
                TextButton.styleFrom(foregroundColor: WelMedTheme.statusLate),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryColor =
        isDark ? const Color(0xFFD67362) : WelMedTheme.primaryMaroon;
    final textPrimary =
        isDark ? WelMedTheme.darkTextPrimary : WelMedTheme.textPrimary;
    final textSecondary =
        isDark ? WelMedTheme.darkTextSecondary : WelMedTheme.textSecondary;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          'Settings & Menu',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: primaryColor,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SanctuaryBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListenableBuilder(
                listenable: storage,
                builder: (context, _) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand Info Card (Centrally Aligned Logo & Details)
                        GlassPanel(
                          padding: const EdgeInsets.symmetric(
                              vertical: 22, horizontal: 20),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : Colors.white.withValues(alpha: 0.95),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white24
                                          : Colors.white,
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                            alpha: isDark ? 0.3 : 0.06),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/images/logo.png',
                                      cacheWidth: 160,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'WelMed Health',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: textPrimary,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Patient: ${storage.patient.name}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: primaryColor,
                                  ),
                                ),
                                if (storage.patient.doctorName.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Care: ${storage.patient.doctorName}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Section: Appearance & Experience
                        _buildSectionHeader(
                            'APPEARANCE & DISPLAY', textSecondary),
                        const SizedBox(height: 8),
                        GlassPanel(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Dark Theme',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Comfortable viewing in low-light environments',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                secondary: Icon(
                                  storage.isDarkMode
                                      ? Icons.dark_mode
                                      : Icons.light_mode,
                                  color: primaryColor,
                                ),
                                activeThumbColor: primaryColor,
                                value: storage.isDarkMode,
                                onChanged: (val) => storage.toggleDarkMode(val),
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Haptic Feedback',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Tactile vibration when logging and confirming doses',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                secondary:
                                    Icon(Icons.vibration, color: primaryColor),
                                activeThumbColor: primaryColor,
                                value: storage.hapticFeedbackEnabled,
                                onChanged: (val) =>
                                    storage.toggleHapticFeedback(val),
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Performance Mode',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Reduces visual blurs to conserve battery and run smoothly',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                secondary: Icon(
                                  Icons.speed_outlined,
                                  color: primaryColor,
                                ),
                                activeThumbColor: primaryColor,
                                value: storage.lowEndDeviceMode,
                                onChanged: (val) =>
                                    storage.toggleLowEndDeviceMode(val),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Section: Notifications & Reminders
                        _buildSectionHeader(
                            'NOTIFICATIONS & REMINDERS', textSecondary),
                        const SizedBox(height: 8),
                        GlassPanel(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Medication Reminders',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Timely alerts for upcoming, due, and late doses',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                secondary: Icon(
                                    Icons.notifications_active_outlined,
                                    color: primaryColor),
                                activeThumbColor: primaryColor,
                                value: storage.notificationsEnabled,
                                onChanged: (val) =>
                                    storage.toggleNotifications(val),
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'High-Priority Alarms',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Allow prominent alerts so critical medication is never missed',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                secondary:
                                    Icon(Icons.alarm_on, color: primaryColor),
                                activeThumbColor: primaryColor,
                                value: storage.criticalAlertsEnabled,
                                onChanged: (val) =>
                                    storage.toggleCriticalAlerts(val),
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.nightlight_round,
                                    color: primaryColor),
                                title: Text(
                                  'Daily Evening Summary Time',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Scheduled at ${TimeUtils.formatTimeString(storage.windDownTime)} to review today\'s checklist',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                trailing: TextButton(
                                  onPressed: () async {
                                    final parts =
                                        storage.windDownTime.split(':');
                                    final initHour =
                                        int.tryParse(parts[0]) ?? 21;
                                    final initMin = parts.length > 1
                                        ? (int.tryParse(parts[1]) ?? 0)
                                        : 0;
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: TimeOfDay(
                                          hour: initHour, minute: initMin),
                                    );
                                    if (picked != null) {
                                      final formatted =
                                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                                      storage.setWindDownTime(formatted);
                                    }
                                  },
                                  child: const Text('Change'),
                                ),
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.bedtime_outlined,
                                    color: primaryColor),
                                title: Text(
                                  'Quiet Hours',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  '${TimeUtils.formatTimeString(storage.quietHoursStart)} to ${TimeUtils.formatTimeString(storage.quietHoursEnd)} (Suppresses non-urgent notifications)',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                trailing: TextButton(
                                  onPressed: () async {
                                    final startParts =
                                        storage.quietHoursStart.split(':');
                                    final pickedStart = await showTimePicker(
                                      context: context,
                                      initialTime: TimeOfDay(
                                        hour: int.tryParse(startParts[0]) ?? 22,
                                        minute: startParts.length > 1
                                            ? (int.tryParse(startParts[1]) ?? 0)
                                            : 0,
                                      ),
                                      helpText: 'SELECT QUIET HOURS START',
                                    );
                                    if (pickedStart != null &&
                                        context.mounted) {
                                      final endParts =
                                          storage.quietHoursEnd.split(':');
                                      final pickedEnd = await showTimePicker(
                                        context: context,
                                        initialTime: TimeOfDay(
                                          hour: int.tryParse(endParts[0]) ?? 7,
                                          minute: endParts.length > 1
                                              ? (int.tryParse(endParts[1]) ?? 0)
                                              : 0,
                                        ),
                                        helpText: 'SELECT QUIET HOURS END',
                                      );
                                      if (pickedEnd != null) {
                                        final sStr =
                                            '${pickedStart.hour.toString().padLeft(2, '0')}:${pickedStart.minute.toString().padLeft(2, '0')}';
                                        final eStr =
                                            '${pickedEnd.hour.toString().padLeft(2, '0')}:${pickedEnd.minute.toString().padLeft(2, '0')}';
                                        storage.setQuietHours(
                                            start: sStr, end: eStr);
                                      }
                                    }
                                  },
                                  child: const Text('Edit'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Section: Care Team & Clinic
                        _buildSectionHeader(
                            'CARE TEAM & CLINIC', textSecondary),
                        const SizedBox(height: 8),
                        GlassPanel(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.badge_outlined,
                                    color: primaryColor),
                                title: Text(
                                  'Patient & Doctor Details',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  storage.patient.doctorName.isNotEmpty
                                      ? 'Doctor: ${storage.patient.doctorName}'
                                      : 'Patient: ${storage.patient.name}',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                trailing: Icon(Icons.chevron_right,
                                    color: textSecondary),
                                onTap: () =>
                                    _showDoctorEditModal(context, storage),
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.vpn_key_outlined,
                                    color: primaryColor),
                                title: Text(
                                  'Clinic Security Code',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  storage.patient.hasFetchedFromServer
                                      ? 'Connected to Dr. ${storage.patient.doctorName}'
                                      : 'No clinic security code linked',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: storage.patient.hasFetchedFromServer
                                        ? WelMedTheme.statusTaken
                                        : textSecondary,
                                  ),
                                ),
                                trailing: Icon(Icons.chevron_right,
                                    color: textSecondary),
                                onTap: () =>
                                    _showSecurityCodeModal(context, storage),
                              ),
                              if (storage.patient.hasFetchedFromServer &&
                                  storage.patient.doctorCode.isNotEmpty) ...[
                                Divider(
                                    height: 1,
                                    color: isDark
                                        ? Colors.white12
                                        : WelMedTheme.border),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(Icons.cloud_download_outlined,
                                      color: primaryColor),
                                  title: Text(
                                    'Refresh Doctor Information',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: textPrimary),
                                  ),
                                  subtitle: Text(
                                    'Re-download your doctor\'s recommendations & clinic details',
                                    style: TextStyle(
                                        fontSize: 12, color: textSecondary),
                                  ),
                                  trailing: Icon(Icons.chevron_right,
                                      color: textSecondary),
                                  onTap: () async {
                                    showDialog(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (ctx) => const Center(
                                          child: CircularProgressIndicator()),
                                    );
                                    try {
                                      final profile = await SupabaseService
                                          .lookupSecurityCode(
                                              storage.patient.doctorCode);
                                      if (context.mounted) {
                                        Navigator.pop(context); // hide loading
                                      }
                                      if (profile != null) {
                                        storage.patient =
                                            storage.patient.copyWith(
                                          doctorName: profile.doctorDisplayName,
                                          medicalAdvice: profile.generalInsight,
                                          googleReviewUrl:
                                              profile.googleReviewUrl,
                                          clinicName: profile.clinicName ?? '',
                                          hasFetchedFromServer: true,
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Doctor info refreshed successfully!'),
                                              backgroundColor:
                                                  WelMedTheme.statusTaken,
                                            ),
                                          );
                                        }
                                      } else {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Could not refresh. Check your connection.'),
                                              backgroundColor:
                                                  WelMedTheme.statusLate,
                                            ),
                                          );
                                        }
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        Navigator.pop(context); // hide loading
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Could not refresh. Check your connection.'),
                                            backgroundColor:
                                                WelMedTheme.statusLate,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ],
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.picture_as_pdf_outlined,
                                    color: primaryColor),
                                title: Text(
                                  'Export PDF Health Report',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  '30-day compliance report formatted for doctor visits',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                trailing: Icon(Icons.chevron_right,
                                    color: textSecondary),
                                onTap: () =>
                                    PdfExportService.exportAndPrint(storage),
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                    Icons.download_for_offline_outlined,
                                    color: primaryColor),
                                title: Text(
                                  'Export Data Backup (JSON)',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Copy an offline JSON backup of your records',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                trailing: Icon(Icons.chevron_right,
                                    color: textSecondary),
                                onTap: () =>
                                    _exportJsonBackup(context, storage),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Section: Data & App Management
                        _buildSectionHeader(
                            'DATA & APP MANAGEMENT', textSecondary),
                        const SizedBox(height: 8),
                        GlassPanel(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.restart_alt,
                                    color: primaryColor),
                                title: Text(
                                  'Replay Welcome Tour',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: textPrimary),
                                ),
                                subtitle: Text(
                                  'Review the introductory guide and feature walkthrough',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                trailing: Icon(Icons.chevron_right,
                                    color: textSecondary),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const OnboardingScreen()),
                                  );
                                },
                              ),
                              Divider(
                                  height: 1,
                                  color: isDark
                                      ? Colors.white12
                                      : WelMedTheme.border),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.delete_forever,
                                    color: WelMedTheme.statusLate),
                                title: const Text(
                                  'Reset All Data',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: WelMedTheme.statusLate,
                                  ),
                                ),
                                subtitle: Text(
                                  'Permanently erase local storage and reset to freshly installed state',
                                  style: TextStyle(
                                      fontSize: 12, color: textSecondary),
                                ),
                                trailing: const Icon(Icons.chevron_right,
                                    color: WelMedTheme.statusLate),
                                onTap: () =>
                                    _confirmResetData(context, storage),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Footer App Info
                        Center(
                          child: Column(
                            children: [
                              Text(
                                'WelMed • Private, Offline-First Medication Companion',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'All medical data stays securely on your device.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: textSecondary.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
          color: color,
        ),
      ),
    );
  }
}
