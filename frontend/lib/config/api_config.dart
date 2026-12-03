/// API base URL and branding.
///
/// Override at launch time:
///   flutter run -d chrome --dart-define=API_URL=http://localhost:8001
///   flutter run -d emulator-5554 --dart-define=API_URL=http://10.0.2.2:8001   (Android emulator)
///   flutter run -d PHONE_ID --dart-define=API_URL=http://192.168.x.x:8001      (real phone, same Wi-Fi)
///   --dart-define=RESTAURANT_NAME="Chez Ama"   (name shown on the home screen)
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8001',
  );

  static const String restaurantName = String.fromEnvironment(
    'RESTAURANT_NAME',
    defaultValue: 'Smart Restaurant',
  );

  static const Duration timeout = Duration(seconds: 10);

  /// Pictures uploaded to the API are stored as "/media/..." paths.
  static String? resolveMediaUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('/') ? '$baseUrl$url' : url;
  }
}
