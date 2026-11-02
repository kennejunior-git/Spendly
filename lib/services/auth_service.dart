import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient _api = ApiClient.instance;
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const _onboardedKey = 'onboarded';

  Future<AppUser> login(String email, String password) async {
    final data =
    await _api.post('/login', {'email': email, 'password': password});
    return _finish(data);
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final data = await _api.post('/register', {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
    return _finish(data);
  }

  /// Asks the server to email a 6-digit reset code.
  Future<void> forgotPassword(String email) async {
    await _api.post('/forgot-password', {'email': email});
  }

  /// Checks the code and sets a new password.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.post('/reset-password', {
      'email': email,
      'code': code,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }

  Future<AppUser> _finish(dynamic data) async {
    await _api.saveToken(data['token'] as String);
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  /// The logged-in user, or null if there is no valid session.
  Future<AppUser?> currentUser() async {
    if (await _api.readToken() == null) return null;
    try {
      final data = await _api.get('/me');
      return AppUser.fromJson(data as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.status == 401) {
        await _api.clearToken();
        return null;
      }
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _api.post('/logout');
    } catch (_) {
      // Even if the server is unreachable, forget the token on this phone.
    }
    await _api.clearToken();
  }

  Future<bool> onboardingSeen() async =>
      (await _storage.read(key: _onboardedKey)) == '1';

  Future<void> markOnboardingSeen() =>
      _storage.write(key: _onboardedKey, value: '1');
}
