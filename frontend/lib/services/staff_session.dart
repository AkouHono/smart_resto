import 'package:flutter/foundation.dart';

import 'api_client.dart';

/// Staff login state. The code is kept in memory only: closing the app logs out.
class StaffSession extends ChangeNotifier {
  StaffSession(this._api);

  final ApiClient _api;

  bool get isLoggedIn => _api.staffCode != null;

  /// Throws ApiException when the code is wrong or the server is unreachable.
  Future<void> login(String code) async {
    final trimmed = code.trim();
    await _api.checkStaffCode(trimmed);
    _api.staffCode = trimmed;
    notifyListeners();
  }

  void logout() {
    _api.staffCode = null;
    notifyListeners();
  }
}
