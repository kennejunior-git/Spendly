import 'package:flutter/material.dart';
import '../data/transaction_store.dart';
import '../theme/app_theme.dart';
import 'formatters.dart';

/// One message shown on the notifications screen.
class AppAlert {
  final IconData icon;
  final Color color;
  final String title;
  final String message;

  /// Warnings turn on the dot on the Home bell.
  final bool warning;

  const AppAlert({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.warning = false,
  });
}

/// Builds the alerts from the data already on the phone.
class Alerts {
  static const _orange = Color(0xFFF2A33A);

  static List<AppAlert> build(TransactionStore store) {
    final now = DateTime.now();
    final budget = store.monthlyBudget;
    final spent = store.expenseFor(now);
    final alerts = <AppAlert>[];

    if (budget > 0) {
      final ratio = spent / budget;
      if (ratio >= 1) {
        alerts.add(AppAlert(
          icon: Icons.error_outline_rounded,
          color: AppColors.error,
          title: 'Over budget',
          message:
          'You are over your monthly budget by ${Fmt.money(spent - budget)}.',
          warning: true,
        ));
      } else if (ratio >= 0.8) {
        alerts.add(AppAlert(
          icon: Icons.warning_amber_rounded,
          color: _orange,
          title: 'Budget almost used',
          message:
          'You have used ${Fmt.percent(ratio)} of your monthly budget. ${Fmt.money(budget - spent)} left.',
          warning: true,
        ));
      } else {
        alerts.add(AppAlert(
          icon: Icons.check_circle_outline_rounded,
          color: AppColors.primary,
          title: 'On track',
          message:
          'You have used ${Fmt.percent(ratio)} of your monthly budget. ${Fmt.money(budget - spent)} left this month.',
        ));
      }
    }

    if (store.all.isEmpty) {
      alerts.add(const AppAlert(
        icon: Icons.add_circle_outline_rounded,
        color: AppColors.primary,
        title: 'Add your first transaction',
        message: 'Tap the + button to record an expense or income.',
      ));
    } else {
      final week =
      store.lastSevenDays().fold<double>(0, (a, b) => a + b);
      if (week > 0) {
        alerts.add(AppAlert(
          icon: Icons.bar_chart_rounded,
          color: AppColors.primary,
          title: 'Last 7 days',
          message: 'You spent ${Fmt.money(week)} in the last 7 days.',
        ));
      }
      final recent = store.all.any((t) => now.difference(t.date).inDays < 7);
      if (!recent) {
        alerts.add(const AppAlert(
          icon: Icons.schedule_rounded,
          color: AppColors.textSecondary,
          title: 'No recent activity',
          message:
          'You have not added a transaction in the last 7 days. Keeping it up to date makes your charts accurate.',
        ));
      }
    }
    return alerts;
  }
}
