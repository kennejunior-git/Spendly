import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers whether the in-app alerts are switched on.
class NotificationPrefs extends ChangeNotifier {
  NotificationPrefs._() {
    _load();
  }
  static final NotificationPrefs instance = NotificationPrefs._();

  static const _key = 'notifications_enabled';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  bool _enabled = true;
  bool get enabled => _enabled;

  Future<void> _load() async {
    try {
      final v = await _storage.read(key: _key);
      if (v != null) {
        _enabled = v == '1';
        notifyListeners();
      }
    } catch (_) {
      // Keep the default (on) if storage is not available.
    }
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    notifyListeners();
    try {
      await _storage.write(key: _key, value: value ? '1' : '0');
    } catch (_) {}
  }
}
