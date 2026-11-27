import 'package:flutter/foundation.dart';

/// Build-time configuration. Override with
/// `flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1`.
class AppConfig {
  AppConfig._();

  static const String _defined = String.fromEnvironment('API_BASE_URL');

  /// Android emulators reach the host machine at 10.0.2.2.
  static String get apiBaseUrl {
    if (_defined.isNotEmpty) return _defined;
    return kIsWeb ? 'http://localhost:5000/api/v1' : 'http://10.0.2.2:5000/api/v1';
  }

  static const String privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://dsesim.app/privacy',
  );

  /// How often live screens refresh while the market is open.
  static const Duration liveRefresh = Duration(seconds: 60);
}
