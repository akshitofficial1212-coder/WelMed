import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Centralized utility for consistent 12-hour AM/PM time formatting across WelMed.
/// Strictly enforces AM/PM format, avoiding raw 24-hour hour representations.
class TimeUtils {
  /// Formats a Flutter [TimeOfDay] into standard 12-hour format with AM/PM (e.g. "8:00 AM", "12:30 PM").
  static String formatTimeOfDay(TimeOfDay time) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    return DateFormat('h:mm a').format(dt);
  }

  /// Formats a [DateTime] into standard 12-hour format with AM/PM (e.g. "8:00 AM", "2:15 PM").
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('h:mm a').format(dateTime);
  }

  /// Takes any time string (e.g. "08:00", "14:30", "8:00 AM", "2:30 pm")
  /// and formats it into standardized 12-hour format with AM/PM (e.g. "8:00 AM", "2:30 PM").
  static String formatTimeString(String rawTime) {
    final trimmed = rawTime.trim();
    if (trimmed.isEmpty) return '';

    // Check if already contains AM/PM
    final upper = trimmed.toUpperCase();
    if (upper.contains('AM') || upper.contains('PM')) {
      try {
        final parsed = DateFormat('h:mm a').parseLoose(upper);
        return DateFormat('h:mm a').format(parsed);
      } catch (_) {
        return trimmed;
      }
    }

    // Otherwise parse as 24-hour "HH:mm" or "H:mm"
    final parts = trimmed.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts[1]) ?? 0;
      final now = DateTime.now();
      final dt = DateTime(now.year, now.month, now.day, hour, minute);
      return DateFormat('h:mm a').format(dt);
    }

    return trimmed;
  }

  /// Parses any time string ("08:00", "14:30", "8:00 AM", "2:30 PM") into [TimeOfDay].
  static TimeOfDay parseToTimeOfDay(String rawTime) {
    final trimmed = rawTime.trim();
    final upper = trimmed.toUpperCase();

    if (upper.contains('AM') || upper.contains('PM')) {
      try {
        final parsed = DateFormat('h:mm a').parseLoose(upper);
        return TimeOfDay(hour: parsed.hour, minute: parsed.minute);
      } catch (_) {}
    }

    final parts = trimmed.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]) ?? 8;
      final minuteStr = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
      final minute = int.tryParse(minuteStr) ?? 0;
      return TimeOfDay(hour: hour, minute: minute);
    }

    return const TimeOfDay(hour: 8, minute: 0);
  }

  /// Converts a [TimeOfDay] into storage string format ("HH:mm") for backward compatibility
  static String toStorageString(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
