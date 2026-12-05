// lib/core/config/supabase_config.dart
import 'package:supabase_flutter/supabase_flutter.dart';

/// Central configuration and safe accessors for Supabase integration.
///
/// Provide credentials via Dart defines when running against a live project:
/// ```bash
/// flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=your_anon_key
/// ```
/// When credentials are not provided, the app runs seamlessly using the
/// persistent local account store so every registration, login, and profile
/// edit workflow remains functional offline.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _initialized = false;

  static bool get isConfigured => url.trim().isNotEmpty && anonKey.trim().isNotEmpty;

  static bool get isInitialized => _initialized && isConfigured;

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured || _initialized) return;
    await Supabase.initialize(
      url: url.trim(),
      anonKey: anonKey.trim(),
    );
    _initialized = true;
  }

  static SupabaseClient? get clientOrNull {
    if (!isInitialized) return null;
    return Supabase.instance.client;
  }
}
