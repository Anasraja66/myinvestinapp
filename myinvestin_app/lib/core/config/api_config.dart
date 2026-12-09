import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String productionUrl = 'https://myinvestin.co.uk';

  /// Optional build-time override:
  /// flutter build apk --dart-define=API_BASE_URL=https://api.yourdomain.com
  static const String envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Default base URL: uses --dart-define if set, otherwise 10.0.2.2 on Android emulator
  /// and 127.0.0.1 on iOS Simulator / Web / Desktop.
  static String get defaultBaseUrl {
    if (envBaseUrl.isNotEmpty) return envBaseUrl;
    return defaultLocalUrl;
  }

  static String get defaultLocalUrl {
    if (kIsWeb) {
      final host = Uri.base.host.isNotEmpty ? Uri.base.host : '127.0.0.1';
      return 'http://$host:8000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }
}
