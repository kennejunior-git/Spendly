import 'package:flutter/foundation.dart' show ChangeNotifier;
import '../models/transaction.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/profile_photo.dart';
import '../utils/formatters.dart';
import 'notification_feed.dart';

/// What changing the currency will do, from the server (before you confirm).
class CurrencyPreview {
  final String from;
  final String to;
  final double rate;
  final int transactions;
  final double budgetBefore;
  final double budgetAfter;

  const CurrencyPreview({
    required this.from,
    required this.to,
    required this.rate,
    required this.transactions,
    required this.budgetBefore,
    required this.budgetAfter,
  });

  factory CurrencyPreview.fromJson(Map<String, dynamic> json) =>
      CurrencyPreview(
        from: json['from'] as String,
        to: json['to'] as String,
        rate: (json['rate'] as num).toDouble(),
        transactions: (json['transactions'] as num).toInt(),
        budgetBefore: (json['budget_before'] as num).toDouble(),
        budgetAfter: (json['budget_after'] as num).toDouble(),
      );
}

/// Holds the logged-in user's data and keeps it in sync with the Laravel API.
class TransactionStore extends ChangeNotifier {
  TransactionStore._();
  static final TransactionStore instance = TransactionStore._();

  final ApiClient _api = ApiClient.instance;

  String userName = '';
  String userEmail = '';

  double _monthlyBudget = 1500;
  double get monthlyBudget => _monthlyBudget;

  CurrencyOption get currency => Fmt.current;

  bool loading = false;
  String? error;

  final List<Transaction> _items = [];
  List<Transaction> get all => List.unmodifiable(_items);

  /// Call after login / app start with the user returned by the API.
  Future<void> start(AppUser user) async {
    userName = user.name;
    userEmail = user.email;
    ProfilePhoto.instance.load(user.email, user.avatarVersion);
    _monthlyBudget = user.monthlyBudget;
    Fmt.current = Fmt.byCode(user.currency);
    notifyListeners();
    await load();
  }

  /// Forget everything (log out).
  void clear() {
    _items.clear();
    userName = '';
    userEmail = '';
    error = null;
    ProfilePhoto.instance.unload();
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _api.get('/transactions');
      final list = (data as List)
          .map((e) => Transaction.fromJson(e as Map<String, dynamic>))
          .toList();
      _items
        ..clear()
        ..addAll(list);
      _sort();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not load your transactions.';
    } finally {
      loading = false;
      notifyListeners();
    }
    // The server writes notifications when things happen: fetch them too.
    NotificationFeed.instance.load();
  }

  Future<void> add(Transaction t) async {
    final data = await _api.post('/transactions', t.toJson());
    _items.add(Transaction.fromJson(data as Map<String, dynamic>));
    _sort();
    notifyListeners();
    NotificationFeed.instance.load();
  }

  Future<void> update(Transaction t) async {
    final data = await _api.put('/transactions/${t.id}', t.toJson());
    final saved = Transaction.fromJson(data as Map<String, dynamic>);
    final i = _items.indexWhere((x) => x.id == t.id);
    if (i == -1) {
      _items.add(saved);
    } else {
      _items[i] = saved;
    }
    _sort();
    notifyListeners();
    NotificationFeed.instance.load();
  }

  /// Removes the row on screen first (so swipe-to-delete feels instant),
  /// then tells the server. If the server fails, the row comes back.
  Future<void> remove(String id) async {
    final i = _items.indexWhere((x) => x.id == id);
    if (i == -1) return;
    final removed = _items.removeAt(i);
    notifyListeners();
    try {
      await _api.delete('/transactions/$id');
      NotificationFeed.instance.load();
    } catch (_) {
      _items.add(removed);
      _sort();
      notifyListeners();
      rethrow;
    }
  }

  /// "Undo" after a delete: creates the transaction again.
  Future<void> restore(Transaction t) async {
    try {
      await add(t);
    } catch (_) {
      // nothing more to do; the list reloads on the next refresh
    }
  }

  /// Saves a new name on the server.
  Future<void> updateName(String name) async {
    final data = await _api.put('/profile', {'name': name});
    userName = data['name'] as String;
    notifyListeners();
  }

  Future<void> saveBudget(double value) async {
    final data = await _api.put('/settings', {'monthly_budget': value});
    _monthlyBudget = (data['monthly_budget'] as num).toDouble();
    notifyListeners();
    NotificationFeed.instance.load();
  }

  /// Asks the server for today's rate and what would be converted.
  Future<CurrencyPreview> previewCurrency(CurrencyOption c) async {
    final data = await _api
        .get('/settings/currency-preview', query: {'to': c.code});
    return CurrencyPreview.fromJson(data as Map<String, dynamic>);
  }

  /// Changes the currency. The server converts every amount and the budget.
  Future<void> saveCurrency(CurrencyOption c) async {
    final data = await _api.put('/settings', {'currency': c.code});
    // Reload the converted amounts before switching the symbol.
    await load();
    _monthlyBudget = (data['monthly_budget'] as num).toDouble();
    Fmt.current = Fmt.byCode(data['currency'] as String);
    notifyListeners();
  }

  void _sort() => _items.sort((a, b) => b.date.compareTo(a.date));

  // ---------- numbers used by the screens ----------

  double get balance => _items.fold(
      0.0, (sum, t) => sum + (t.isExpense ? -t.amount : t.amount));

  bool _sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  double incomeFor(DateTime month) => _items
      .where((t) => !t.isExpense && _sameMonth(t.date, month))
      .fold(0.0, (s, t) => s + t.amount);

  double expenseFor(DateTime month) => _items
      .where((t) => t.isExpense && _sameMonth(t.date, month))
      .fold(0.0, (s, t) => s + t.amount);

  /// Expense totals per category for a month, biggest first.
  Map<Category, double> expenseByCategory(DateTime month) {
    final map = <Category, double>{};
    for (final t in _items) {
      if (t.isExpense && _sameMonth(t.date, month)) {
        map[t.category] = (map[t.category] ?? 0) + t.amount;
      }
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in entries) e.key: e.value};
  }

  /// Expenses for each of the last 7 days (oldest first, today last).
  List<double> lastSevenDays() {
    final today = DateTime.now();
    return List.generate(7, (i) {
      final day = DateTime(today.year, today.month, today.day - (6 - i));
      return _items
          .where((t) =>
      t.isExpense &&
          t.date.year == day.year &&
          t.date.month == day.month &&
          t.date.day == day.day)
          .fold(0.0, (s, t) => s + t.amount);
    });
  }
}
