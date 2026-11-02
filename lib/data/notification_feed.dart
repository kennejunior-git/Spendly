import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../services/api_client.dart';

/// The notifications saved on the server for the logged-in user.
class NotificationFeed extends ChangeNotifier {
  NotificationFeed._();
  static final NotificationFeed instance = NotificationFeed._();

  final ApiClient _api = ApiClient.instance;

  final List<AppNotification> _items = [];
  List<AppNotification> get items => List.unmodifiable(_items);
  int get unread => _items.where((n) => !n.isRead).length;

  bool loading = false;
  bool loaded = false;
  String? error;

  Future<void> load() async {
    if (!loaded) {
      loading = true;
      notifyListeners();
    }
    try {
      final data = await _api.get('/notifications');
      final list = (data['items'] as List)
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
      _items
        ..clear()
        ..addAll(list);
      error = null;
      loaded = true;
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not load your notifications.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> markRead(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i == -1 || _items[i].isRead) return;
    _items[i].isRead = true;
    notifyListeners();
    try {
      await _api.post('/notifications/$id/read');
    } catch (_) {
      // The next refresh puts the server's state back.
    }
  }

  Future<void> markAllRead() async {
    for (final n in _items) {
      n.isRead = true;
    }
    notifyListeners();
    try {
      await _api.post('/notifications/read-all');
    } catch (_) {}
  }

  Future<void> remove(String id) async {
    _items.removeWhere((n) => n.id == id);
    notifyListeners();
    try {
      await _api.delete('/notifications/$id');
    } catch (_) {}
  }

  Future<void> clearAll() async {
    _items.clear();
    notifyListeners();
    try {
      await _api.delete('/notifications');
    } catch (_) {}
  }

  /// Forget everything (log out).
  void reset() {
    _items.clear();
    loaded = false;
    loading = false;
    error = null;
    notifyListeners();
  }
}
