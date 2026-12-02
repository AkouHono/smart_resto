/// API base URL.
///
/// Override at launch time:
///   flutter run -d chrome --web-port 4200 --dart-define=API_URL=http://localhost:8001
///   flutter run -d emulator-5554 --dart-define=API_URL=http://10.0.2.2:8001   (Android emulator)
///   flutter run -d PHONE_ID --dart-define=API_URL=http://192.168.x.x:8001      (real phone, same Wi-Fi)
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:8001',
  );

  static const Duration timeout = Duration(seconds: 10);
}
