import 'package:flutter/foundation.dart' show kIsWeb;

/// Environment-aware URL configuration for Doctrine Discovered.
///
/// Values can be injected at build time via `--dart-define` (no `.env` files
/// needed). When running on Flutter Web without explicit defines, staging vs.
/// production is inferred automatically from `Uri.base.host`.
class AppConfig {
  const AppConfig._();

  static const String _definedEnv = String.fromEnvironment('APP_ENV');
  static const String _definedAppUrl = String.fromEnvironment('APP_URL');
  static const String _definedLandingUrl = String.fromEnvironment(
    'LANDING_URL',
  );

  /// True when running in the staging/testing environment (`preview` branch,
  /// `testing.*`, or Cloudflare `*.pages.dev` preview domains).
  static bool get isStaging {
    if (_definedEnv.isNotEmpty) {
      return _definedEnv.toLowerCase() != 'production';
    }
    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      return host.startsWith('testing.') ||
          host.endsWith('.pages.dev') ||
          host == 'localhost' ||
          host == '127.0.0.1';
    }
    return false;
  }

  /// Base URL of the Flutter web application for the current environment.
  static String get appUrl {
    if (_definedAppUrl.isNotEmpty) return _definedAppUrl;
    return isStaging
        ? 'https://testing.doctrinediscovered.app'
        : 'https://doctrinediscovered.app';
  }

  /// Base URL of the static marketing site for the current environment.
  static String get landingUrl {
    if (_definedLandingUrl.isNotEmpty) return _definedLandingUrl;
    return isStaging
        ? 'https://testing.doctrinediscovered.com'
        : 'https://doctrinediscovered.com';
  }

  static String get privacyPolicyUrl => '$landingUrl/privacy.html';
  static String get supportUrl => '$landingUrl/support.html';
}
