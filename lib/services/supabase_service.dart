import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Result of a security code lookup from the WelMed backend
class DoctorLookupResult {
  final String generalInsight;
  final String googleReviewUrl;
  final String doctorDisplayName;
  final String? clinicName;

  const DoctorLookupResult({
    required this.generalInsight,
    required this.googleReviewUrl,
    required this.doctorDisplayName,
    this.clinicName,
  });

  factory DoctorLookupResult.fromJson(Map<String, dynamic> json) {
    return DoctorLookupResult(
      generalInsight: json['generalInsight'] as String? ?? '',
      googleReviewUrl: json['googleReviewUrl'] as String? ?? '',
      doctorDisplayName: json['displayName'] as String? ?? '',
      clinicName: json['clinicName'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'generalInsight': generalInsight,
    'googleReviewUrl': googleReviewUrl,
    'doctorDisplayName': doctorDisplayName,
    'clinicName': clinicName,
  };
}

/// Thin communication layer for the WelMed backend.
/// The app calls this at most ONCE during onboarding (if user enters a code),
/// and optionally from Settings for manual refresh.
/// No other network calls happen — everything else is local.
class SupabaseService {
  static bool _initialized = false;

  static const String _supabaseUrl = 'https://ocpmuvcjjvpfeoyhroiq.supabase.co';
  static const String _supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9jcG11dmNqanZwZmVveWhyb2lxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODk4MjIwNjEsImV4cCI6MjEwNTM5ODA2MX0._kdMmAdEYjn8fXTjNbDqEDdIFadPZyQIavmBKc6BE1c';

  /// The website API base URL — the lookup endpoint lives here
  static const String _apiBaseUrl = 'https://welmed.ai.studio';

  /// Initialize Supabase client — call once in main()
  static Future<void> init() async {
    if (_initialized) return;
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseAnonKey,
    );
    _initialized = true;
  }

  static SupabaseClient get _client => Supabase.instance.client;

  /// Look up a security code via the WelMed website API.
  /// The server handles HMAC hashing — we send the raw code.
  /// Returns null on any error (generic "unavailable" shown in UI).
  static Future<DoctorLookupResult?> lookupSecurityCode(String rawCode) async {
    try {
      debugPrint('[WelMed] Looking up security code...');
      final url = Uri.parse('$_apiBaseUrl/functions/v1/lookup-security-code');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'securityCode': rawCode.trim()}),
      );

      debugPrint('[WelMed] Response status: ${response.statusCode}');
      debugPrint('[WelMed] Response body: ${response.body}');

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data.containsKey('error')) {
        debugPrint('[WelMed] Server returned error: ${data['error']}');
        return null;
      }

      debugPrint('[WelMed] Success! Doctor: ${data['displayName']}');
      return DoctorLookupResult.fromJson(data);
    } catch (e, stackTrace) {
      debugPrint('[WelMed] LOOKUP FAILED: $e');
      debugPrint('[WelMed] Stack: $stackTrace');
      return null;
    }
  }

  /// Track app activation (first-time use) for download/usage analytics.
  /// This inserts a single row — no patient data is stored.
  static Future<void> trackAppActivation() async {
    try {
      String platform = 'unknown';
      if (kIsWeb) {
        platform = 'web';
      } else {
        // Only import Platform on non-web
        try {
          final p = defaultTargetPlatform;
          if (p == TargetPlatform.android) platform = 'android';
          if (p == TargetPlatform.iOS) platform = 'ios';
          if (p == TargetPlatform.windows) platform = 'windows';
          if (p == TargetPlatform.macOS) platform = 'macos';
          if (p == TargetPlatform.linux) platform = 'linux';
        } catch (_) {}
      }

      await _client.from('app_activations').insert({
        'device_platform': platform,
        'app_version': '1.0.0',
      });
    } catch (_) {
      // Silent fail — tracking is non-critical
    }
  }
}
